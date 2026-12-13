using el.Application.Queries;
using el.Application.Security;
using el.Application.Settlements;
using el.Domain.Ledger;
using el.Infrastructure.Security;
using Microsoft.EntityFrameworkCore;

namespace el.Infrastructure.Persistence;

internal sealed class ClientReadQueries(ExactLedgerDbContext db) : IClientReadQueries
{
    public async Task<IReadOnlyList<DisplayName>> PartyNamesAsync(Guid[] ids, AuthenticatedIdentity identity, CancellationToken ct)
    {
        var global = identity.Roles.Any(role => role is IdentityRoles.FinanceOperator
            or IdentityRoles.ConfigurationAdministrator or IdentityRoles.Auditor);
        var client = identity.Roles.Contains(IdentityRoles.Integrator) ? identity.ClientId : null;
        var party = identity.Roles.Contains(IdentityRoles.Payee) ? identity.PartyId : null;
        return await db.Database.SqlQuery<DisplayName>($"""
            SELECT p.id AS "Id", p.name AS "Name" FROM ledger.parties p
            WHERE p.id = ANY({ids}) AND ({global} OR p.id = {party}::uuid OR EXISTS (
                SELECT 1 FROM ledger.settlement_allocations a
                JOIN ledger.settlements s ON s.id = a.settlement_id
                WHERE a.party_id = p.id AND s.client_id = {client}::text))
            ORDER BY p.id
            """).ToListAsync(ct);
    }

    public async Task<IReadOnlyList<DisplayName>> UserNamesAsync(Guid[] ids, CancellationToken ct) =>
        await db.Set<IdentityRecord>().AsNoTracking().Where(row => ids.Contains(row.Id))
            .OrderBy(row => row.Id).Select(row => new DisplayName(row.Id, row.Username)).ToListAsync(ct);

    public Task<long> SettlementCountAsync(SettlementVisibility scope, string? currency, CancellationToken ct) =>
        db.Set<SettlementRecord>().LongCountAsync(s => (currency == null || s.Currency == currency)
            && (scope.All || (scope.ClientId != null && s.ClientId == scope.ClientId)
                || (scope.PartyId != null && db.Set<SettlementAllocationRecord>()
                    .Any(a => a.SettlementId == s.Id && a.PartyId == scope.PartyId))), ct);

    public Task<long> PartyCountAsync(CancellationToken ct) => db.Set<Party>().LongCountAsync(ct);

    public Task<long> BatchCountAsync(CancellationToken ct) =>
        db.Database.SqlQuery<long>($"SELECT count(*) AS \"Value\" FROM ledger.clearing_batches").SingleAsync(ct);

    public async Task<EscrowReadPage> EscrowAsync(Guid? settlementId, Guid? partyId, string? currency, string? state,
        DateTimeOffset asOfUtc, int offset, int limit, CancellationToken ct)
    {
        var query = EscrowQuery().Where(h => (settlementId == null || h.SettlementId == settlementId)
            && (partyId == null || h.PartyId == partyId) && (currency == null || h.Currency == currency));
        var groups = await query.GroupBy(h => h.State).Select(g => new
        {
            State = g.Key, Count = g.LongCount(), Due = g.LongCount(h => h.DueAtUtc <= asOfUtc),
        }).ToListAsync(ct);
        long Count(string value) => groups.Where(g => g.State == value).Sum(g => g.Count);
        var counts = new EscrowCounts(groups.Sum(g => g.Count), Count("Held"),
            groups.Where(g => g.State == "Held").Sum(g => g.Due), Count("Released"), Count("Refunded"));
        var filtered = state switch
        {
            "held" => query.Where(h => h.State == "Held"),
            "due" => query.Where(h => h.State == "Held" && h.DueAtUtc <= asOfUtc),
            "released" => query.Where(h => h.State == "Released"),
            "refunded" => query.Where(h => h.State == "Refunded"),
            _ => query,
        };
        var total = state switch
        {
            "held" => counts.Held, "due" => counts.Due, "released" => counts.Released,
            "refunded" => counts.Refunded, _ => counts.Total,
        };
        var items = await filtered.OrderBy(h => h.DueAtUtc).ThenBy(h => h.Id).Skip(offset).Take(limit).ToListAsync(ct);
        return new(items, counts, total);
    }

    public async Task<IReadOnlyList<EscrowReadRow>> EscrowDetailsAsync(Guid[] ids, CancellationToken ct) =>
        await EscrowQuery().Where(h => ids.Contains(h.Id)).ToListAsync(ct);

    private IQueryable<EscrowReadRow> EscrowQuery() => db.Database.SqlQuery<EscrowReadRow>($"""
        SELECT h.id AS "Id", h.settlement_id AS "SettlementId", h.party_id AS "PartyId", h.currency AS "Currency",
               h.original_held_minor AS "HeldMinor", COALESCE(t.state, 'Held') AS "State", h.due_at_utc AS "DueAtUtc",
               s.trade_id AS "TradeId", CASE WHEN t.state = 'Released' THEN t.occurred_at_utc END AS "ReleasedAtUtc"
        FROM ledger.escrow_holds h JOIN ledger.settlements s ON s.id = h.settlement_id
        LEFT JOIN ledger.escrow_hold_transitions t ON t.hold_id = h.id
        """);
}
