#if DEBUG
import SwiftUI

struct PreviewSettlementsRepository: SettlementsRepositoryProviding {
    var empty = false
    var fails = false
    var payee = false

    func load(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> SettlementPage {
        if fails { throw APIError.transport }
        let items: [SettlementListItem] = try (0..<(empty ? 0 : 42)).compactMap { index in
            let selectedCurrency = LedgerCurrency.allCases[index % 3]
            if let currency, selectedCurrency != currency { return nil }
            let amount = try MoneyAmount(amount: selectedCurrency == .jpy ? "42800" : selectedCurrency == .usd ? "250.00" : "124.500", currency: selectedCurrency)
            return SettlementListItem(id: UUID(uuidString: String(format: "20000000-0000-0000-0000-%012d", index + 1))!,
                                      postedAtUtc: Date().addingTimeInterval(-Double(index) * 3600), currency: selectedCurrency,
                                      gross: payee ? nil : amount, clientId: payee ? nil : "demo-client",
                                      tradeId: payee ? nil : "DEMO-\(index + 1)",
                                      allocations: payee ? [OwnAllocation(component: "Payable", amount: amount)] : nil)
        }
        return SettlementPage(items: Array(items.dropFirst(offset).prefix(limit)), offset: offset, limit: limit,
                              hasMore: offset < items.count && items.count - offset > limit)
    }
}

#Preview("Settlements · Finance") {
    SettlementsView(user: PreviewOverviewRepository.session().user, repository: PreviewSettlementsRepository())
}
#Preview("Settlements · Payee dark") {
    SettlementsView(user: PreviewOverviewRepository.session(role: "Payee").user, repository: PreviewSettlementsRepository(payee: true))
        .preferredColorScheme(.dark)
}
#Preview("Settlements · Empty") {
    SettlementsView(user: PreviewOverviewRepository.session().user, repository: PreviewSettlementsRepository(empty: true))
}
#Preview("Settlements · Error") {
    SettlementsView(user: PreviewOverviewRepository.session().user, repository: PreviewSettlementsRepository(fails: true))
}
#Preview("Bottom navigation") {
    MainTabView(session: PreviewOverviewRepository.session(), overviewRepository: PreviewOverviewRepository(),
                settlementsRepository: PreviewSettlementsRepository(), escrowRepository: PreviewEscrowRepository(), reportsRepository: PreviewReportsRepository(), statementsRepository: PreviewStatementsRepository(), signOut: {})
}
#endif
