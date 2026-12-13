using el.Application.Queries;
using System.Globalization;
using el.Application.Security;
using el.Api.Authentication;
using el.Application.Settlements;
using el.Domain.Common;
using el.Domain.Settlements;
using el.Api.Errors;

namespace el.Api.Escrow;

/// <summary>An escrow hold and its effective state (Held, Released or Refunded).</summary>
public sealed record EscrowHoldResponse(Guid Id, Guid SettlementId, Guid PartyId, Money Held, Money Released,
    string State, DateTimeOffset DueAtUtc, string? TradeId = null, DateTimeOffset? ReleasedAtUtc = null);

/// <summary>The stored result of a full release; repeating the release returns the same result.</summary>
public sealed record EscrowReleaseResponse(Guid HoldId, Guid SettlementId, Guid PartyId, Guid JournalEntryId,
    Money Amount, DateTimeOffset ReleasedAtUtc);

/// <summary>A due hold the run skipped; it stays Held and is retried on the next run.</summary>
public sealed record SkippedEscrowReleaseResponse(Guid HoldId, string Code);

/// <summary>The result of releasing every hold due now.</summary>
public sealed record DueEscrowReleaseResponse(IReadOnlyList<EscrowReleaseResponse> Released,
    IReadOnlyList<SkippedEscrowReleaseResponse> Skipped);

public static class EscrowEndpoints
{
    public static IEndpointRouteBuilder MapEscrowEndpoints(this IEndpointRouteBuilder endpoints)
    {
        var group = endpoints.MapGroup("/v1/escrow").WithTags("Escrow");
        group.MapGet("/", ListAsync).WithName("ListEscrow")
            .RequireAuthorization(Permission.ReadBalancesAndPayouts.ToString()).Produces<IReadOnlyList<EscrowHoldResponse>>();
        group.MapPost("/{id:guid}/release", ReleaseAsync).WithName("ReleaseEscrow")
            .RequireAuthorization(Permission.ReleaseEscrow.ToString()).Produces<EscrowReleaseResponse>();
        group.MapGet("/counts", CountsAsync).WithName("CountEscrow")
            .RequireAuthorization(Permission.ReadBalancesAndPayouts.ToString()).Produces<EscrowCounts>();
        group.MapGet("/holds/{id:guid}", ReadHoldAsync).WithName("ReadEscrowHold")
            .RequireAuthorization(Permission.ReadBalancesAndPayouts.ToString()).Produces<EscrowHoldResponse>();
        group.MapGet("/holds", ListHoldsAsync).WithName("ListEscrowHolds")
            .RequireAuthorization(Permission.ReadBalancesAndPayouts.ToString()).Produces<IReadOnlyList<EscrowHoldResponse>>();
        group.MapPost("/holds/{id:guid}/release", ReleaseAsync).WithName("ReleaseEscrowHold")
            .RequireAuthorization(Permission.ReleaseEscrow.ToString()).Produces<EscrowReleaseResponse>();
        group.MapPost("/releases", ReleaseDueAsync).WithName("ReleaseDueEscrowHolds")
            .RequireAuthorization(Permission.ReleaseEscrow.ToString()).Produces<DueEscrowReleaseResponse>();
        group.ProducesProblem(400).ProducesProblem(401).ProducesProblem(403).ProducesProblem(404).ProducesProblem(409).ProducesProblem(503);
        return endpoints;
    }

    /// <summary>Read one hold and its effective state.</summary>
    public static async Task<IResult> ReadHoldAsync(Guid id, HttpContext context, IEscrowStore store, IClientReadQueries queries, CancellationToken ct)
    {
        var hold = await store.GetHoldAsync(id, ct);
        if (hold is null || !ResourceAccess.Party(RequestIdentity.Get(context), hold.PartyId)) return Results.NotFound();
        var details = (await queries.EscrowDetailsAsync([hold.Id], ct)).Single();
        return Results.Ok(ToResponse(details));
    }

    /// <summary>List escrow across settlements, with bounded pagination and Payee ownership (PRP route).</summary>
    public static async Task<IResult> ListAsync(Guid? settlementId, string? currency, string? state, int? offset, int? limit,
        HttpContext context, IClientReadQueries queries, TimeProvider clock, CancellationToken ct)
    {
        state = state?.ToLowerInvariant();
        if (state is not (null or "held" or "due" or "released" or "refunded")
            || settlementId == Guid.Empty || (currency is not null && currency is not ("USD" or "JPY" or "KWD"))
            || (offset ?? 0) < 0 || (limit ?? 50) is < 1 or > 100)
            return ApiErrorResponses.Validation(context, new Dictionary<string, string[]> { ["filters"] = ["Use a valid settlement/currency, offset >= 0 and limit 1 to 100."] });
        var identity = RequestIdentity.Get(context);
        var global = ResourceAccess.Party(identity, null);
        if (!global && identity.PartyId is null) return Results.Forbid();
        var page = await queries.EscrowAsync(settlementId, global ? null : identity.PartyId, currency, state,
            clock.GetUtcNow(), offset ?? 0, limit ?? 50, ct);
        context.Response.Headers["X-Total-Count"] = page.TotalCount.ToString(CultureInfo.InvariantCulture);
        return Results.Ok(page.Items.Select(ToResponse).ToArray());
    }

    /// <summary>List the holds created by one settlement.</summary>
    public static async Task<IResult> ListHoldsAsync(Guid settlementId, HttpContext context, IEscrowStore store, IClientReadQueries queries, CancellationToken ct)
    {
        var identity = RequestIdentity.Get(context);
        var holds = (await store.HoldsForSettlementAsync(settlementId, ct))
            .Where(hold => ResourceAccess.Party(identity, hold.PartyId)).ToArray();
        var details = (await queries.EscrowDetailsAsync(holds.Select(h => h.Id).ToArray(), ct)).ToDictionary(h => h.Id);
        return Results.Ok(holds.Select(h => ToResponse(details[h.Id])).ToArray());
    }

    /// <summary>
    /// Release one due hold in full (Dr Escrow / Cr Payable). Repeating the call returns the original
    /// result; a hold that is not due or was refunded returns 409.
    /// </summary>
    public static async Task<IResult> ReleaseAsync(Guid id, EscrowService service, CancellationToken ct)
    {
        try
        {
            return Results.Ok(ToResponse(await service.ReleaseAsync(id, ct)));
        }
        catch (EscrowHoldNotFoundException)
        {
            return Results.NotFound();
        }
    }

    /// <summary>Scheduler entry point: release every hold due now. Ineligible holds are reported and stay Held.</summary>
    public static async Task<IResult> ReleaseDueAsync(EscrowService service, CancellationToken ct)
    {
        var result = await service.ReleaseDueAsync(ct);
        return Results.Ok(new DueEscrowReleaseResponse(result.Released.Select(ToResponse).ToArray(),
            result.Skipped.Select(row => new SkippedEscrowReleaseResponse(row.HoldId, row.Code)).ToArray()));
    }

    /// <summary>Count all visible holds by state; due is the subset of Held that is due now.</summary>
    public static async Task<IResult> CountsAsync(Guid? settlementId, string? currency, HttpContext context,
        IClientReadQueries queries, TimeProvider clock, CancellationToken ct)
    {
        if (settlementId == Guid.Empty || (currency is not null && currency is not ("USD" or "JPY" or "KWD")))
            return ApiErrorResponses.Validation(context, new Dictionary<string, string[]> { ["filters"] = ["Use a valid settlement and USD/JPY/KWD."] });
        var identity = RequestIdentity.Get(context);
        var global = ResourceAccess.Party(identity, null);
        if (!global && identity.PartyId is null) return Results.Forbid();
        var page = await queries.EscrowAsync(settlementId, global ? null : identity.PartyId, currency, null,
            clock.GetUtcNow(), 0, 0, ct);
        return Results.Ok(page.Counts);
    }

    private static EscrowHoldResponse ToResponse(EscrowReadRow row)
    {
        var currency = CurrencyCode.Parse(row.Currency);
        var held = Money.FromMinorUnits(row.HeldMinor, currency);
        return new(row.Id, row.SettlementId, row.PartyId, held,
            row.State == "Released" ? held : Money.Zero(currency), row.State, row.DueAtUtc, row.TradeId, row.ReleasedAtUtc);
    }

    private static EscrowReleaseResponse ToResponse(EscrowRelease release) => new(release.HoldId, release.SettlementId, release.PartyId,
        release.JournalEntryId, Money.FromMinorUnits(release.AmountMinor, CurrencyCode.Parse(release.Currency)), release.ReleasedAtUtc);
}
