import Foundation

@MainActor
protocol OverviewRepositoryProviding {
    func load(currency: LedgerCurrency, access: OverviewAccess) async throws -> OverviewSnapshot
}

@MainActor
final class OverviewRepository: OverviewRepositoryProviding {
    private let apiService: any ReportsAPIProviding & SettlementsAPIProviding
    init(apiService: any ReportsAPIProviding & SettlementsAPIProviding) { self.apiService = apiService }

    func load(currency: LedgerCurrency, access: OverviewAccess) async throws -> OverviewSnapshot {
        async let summary = summary(currency: currency, allowed: access.canReadBalances)
        async let recent = recent(currency: currency, allowed: access.canReadSettlements)
        let (balances, page) = try await (summary, recent)
        try Task.checkCancellation()
        return OverviewSnapshot(currency: currency, summary: balances, settlements: page?.items ?? [],
                                hasMoreSettlements: page?.hasMore ?? false, loadedAt: Date())
    }

    private func summary(currency: LedgerCurrency, allowed: Bool) async throws -> OverviewSummary? {
        guard allowed else { return nil }
        var available = MoneyAmount.zero(currency), payable = MoneyAmount.zero(currency)
        var reserved = MoneyAmount.zero(currency), escrow = MoneyAmount.zero(currency)
        var offset = 0, expectedCount: Int?
        var seen = Set<UUID>()
        repeat {
            try Task.checkCancellation()
            let page = try await apiService.report(.accountBalances, currency: currency, offset: offset, limit: 1000)
            try validate(page, kind: .accountBalances, currency: currency, offset: offset)
            if let expectedCount, expectedCount != page.recordCount { throw APIError.invalidResponse }
            expectedCount = page.recordCount
            guard page.rows.count <= page.recordCount - offset,
                  !page.rows.isEmpty || offset == page.recordCount else { throw APIError.invalidResponse }
            for raw in page.rows {
                let row = try AccountBalanceRow(row: raw, currency: currency)
                guard seen.insert(row.id).inserted else { throw APIError.invalidResponse }
                if row.type == "Payable" {
                    available = try available.adding(row.available)
                    payable = try payable.adding(row.balance)
                    reserved = try reserved.adding(row.reserved)
                } else if row.type == "Escrow" {
                    escrow = try escrow.adding(row.balance)
                }
            }
            offset += page.rows.count
        } while offset < (expectedCount ?? 0)

        // Report totals cover the full filtered dataset even when requesting only one row.
        let payout = try await apiService.report(.payoutInstructions, currency: currency, offset: 0, limit: 1)
        try validate(payout, kind: .payoutInstructions, currency: currency, offset: 0)
        guard payout.totals.count <= 1, payout.totals.allSatisfy({ $0.currency == currency }) else { throw APIError.invalidResponse }
        let paid: MoneyAmount
        if let amount = payout.totals.first?.amounts["paid"] {
            paid = try MoneyAmount(amount: amount, currency: currency)
        } else if payout.recordCount == 0 && payout.totals.isEmpty {
            paid = .zero(currency)
        } else { throw APIError.invalidResponse }
        return OverviewSummary(available: available, payable: payable, reserved: reserved, escrow: escrow, confirmedPayouts: paid)
    }

    private func validate(_ page: ReportResponse, kind: ReportKind, currency: LedgerCurrency, offset: Int) throws {
        guard page.kind == kind.rawValue, page.filter.currency == currency.rawValue,
              page.offset == offset, (1...1000).contains(page.limit),
              (0...100_000).contains(page.recordCount), offset <= page.recordCount,
              page.rows.count <= page.limit else { throw APIError.invalidResponse }
    }

    private func recent(currency: LedgerCurrency, allowed: Bool) async throws -> SettlementPage? {
        guard allowed else { return nil }
        let page = try await apiService.settlements(currency: currency, offset: 0, limit: 5)
        guard page.offset == 0, page.items.count <= 5,
              Set(page.items.map(\.id)).count == page.items.count else { throw APIError.invalidResponse }
        for row in page.items {
            guard row.currency == currency, row.gross.map({ $0.currency == currency }) ?? true,
                  row.allocations?.allSatisfy({ $0.amount.currency == currency }) ?? true else { throw APIError.invalidResponse }
        }
        return page
    }
}
