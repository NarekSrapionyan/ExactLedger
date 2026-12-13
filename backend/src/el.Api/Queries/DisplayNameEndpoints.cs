using el.Api.Authentication;
using el.Api.Errors;
using el.Application.Queries;
using el.Application.Security;

namespace el.Api.Queries;

public static class DisplayNameEndpoints
{
    public static IEndpointRouteBuilder MapDisplayNameEndpoints(this IEndpointRouteBuilder endpoints)
    {
        endpoints.MapGet("/v1/parties/names", PartiesAsync).WithName("ReadPartyNames").WithTags("Participants")
            .RequireAuthorization().Produces<IReadOnlyList<DisplayName>>().ProducesProblem(400).ProducesProblem(401);
        endpoints.MapGet("/v1/users/names", UsersAsync).WithName("ReadUserNames").WithTags("Audit")
            .RequireAuthorization(Permission.ReadAudit.ToString()).Produces<IReadOnlyList<DisplayName>>()
            .ProducesProblem(400).ProducesProblem(401).ProducesProblem(403);
        return endpoints;
    }

    /// <summary>Resolve up to 100 participant names within the caller's existing access scope.</summary>
    public static async Task<IResult> PartiesAsync(string? ids, HttpContext context, IClientReadQueries queries, CancellationToken ct) =>
        Parse(ids) is { } keys ? Results.Ok(await queries.PartyNamesAsync(keys, RequestIdentity.Get(context), ct)) : Invalid(context);

    /// <summary>Resolve up to 100 actor usernames for Finance/Admin/Auditor display.</summary>
    public static async Task<IResult> UsersAsync(string? ids, HttpContext context, IClientReadQueries queries, CancellationToken ct) =>
        Parse(ids) is { } keys ? Results.Ok(await queries.UserNamesAsync(keys, ct)) : Invalid(context);

    private static Guid[]? Parse(string? ids)
    {
        if (string.IsNullOrWhiteSpace(ids)) return null;
        var values = ids.Split(',', StringSplitOptions.TrimEntries);
        if (values.Length is < 1 or > 100) return null;
        var keys = new List<Guid>();
        foreach (var value in values)
        {
            if (!Guid.TryParse(value, out var id) || id == Guid.Empty) return null;
            keys.Add(id);
        }
        return keys.Distinct().ToArray();
    }

    private static IResult Invalid(HttpContext context) => ApiErrorResponses.Validation(context,
        new Dictionary<string, string[]> { ["ids"] = ["Supply 1 to 100 comma-separated, non-empty UUIDs."] });
}
