using el.Application.Security;
using el.Application.Settlements;

namespace el.Application.Queries;

public sealed record DisplayName(Guid Id, string Name);
public sealed record EscrowReadRow(Guid Id, Guid SettlementId, Guid PartyId, string Currency, long HeldMinor,
    string State, DateTimeOffset DueAtUtc, string TradeId, DateTimeOffset? ReleasedAtUtc);
public sealed record EscrowCounts(long Total, long Held, long Due, long Released, long Refunded);
public sealed record EscrowReadPage(IReadOnlyList<EscrowReadRow> Items, EscrowCounts Counts, long TotalCount);

/// <summary>Bounded display lookups and metadata for client read screens.</summary>
public interface IClientReadQueries
{
    Task<IReadOnlyList<DisplayName>> PartyNamesAsync(Guid[] ids, AuthenticatedIdentity identity, CancellationToken ct);
    Task<IReadOnlyList<DisplayName>> UserNamesAsync(Guid[] ids, CancellationToken ct);
    Task<long> SettlementCountAsync(SettlementVisibility scope, string? currency, CancellationToken ct);
    Task<long> PartyCountAsync(CancellationToken ct);
    Task<long> BatchCountAsync(CancellationToken ct);
    Task<EscrowReadPage> EscrowAsync(Guid? settlementId, Guid? partyId, string? currency, string? state,
        DateTimeOffset asOfUtc, int offset, int limit, CancellationToken ct);
    Task<IReadOnlyList<EscrowReadRow>> EscrowDetailsAsync(Guid[] ids, CancellationToken ct);
}
