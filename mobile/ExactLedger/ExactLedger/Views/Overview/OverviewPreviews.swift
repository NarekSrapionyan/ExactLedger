#if DEBUG
import SwiftUI

struct PreviewOverviewRepository: OverviewRepositoryProviding {
    var empty = false
    var fails = false
    func load(currency: LedgerCurrency, access: OverviewAccess) async throws -> OverviewSnapshot {
        if fails { throw APIError.transport }
        func money(_ whole: String) throws -> MoneyAmount {
            if empty { return .zero(currency) }
            return try MoneyAmount(amount: whole + (currency.precision == 0 ? "" : "." + String(repeating: "0", count: currency.precision)), currency: currency)
        }
        let summary = try OverviewSummary(available: money("48290"), payable: money("62410"), reserved: money("14120"),
                                          escrow: money("9420"), confirmedPayouts: money("194820"))
        let item = try SettlementListItem(id: UUID(), postedAtUtc: Date(), currency: currency,
                                         gross: access.ownSettlementsOnly ? nil : money("250"), clientId: nil,
                                         tradeId: access.ownSettlementsOnly ? nil : "trade-88412",
                                         allocations: access.ownSettlementsOnly ? [OwnAllocation(component: "Payable", amount: money("184"))] : nil)
        return OverviewSnapshot(currency: currency, summary: access.canReadBalances ? summary : nil,
                                settlements: empty ? [] : [item], hasMoreSettlements: false, loadedAt: Date())
    }
    static func session(role: String = "FinanceOperator") -> AuthSession {
        AuthSession(user: AuthenticatedUser(id: "preview", username: "preview", roles: [role], clientId: nil, partyId: nil), expiresAt: .distantFuture)
    }
}

#Preview("Overview · Finance") {
    OverviewView(session: PreviewOverviewRepository.session(), repository: PreviewOverviewRepository(), signOut: {})
}
#Preview("Overview · Payee dark") {
    OverviewView(session: PreviewOverviewRepository.session(role: "Payee"), repository: PreviewOverviewRepository(), signOut: {})
        .preferredColorScheme(.dark)
}
#Preview("Overview · Empty") {
    OverviewView(session: PreviewOverviewRepository.session(), repository: PreviewOverviewRepository(empty: true), signOut: {})
}
#Preview("Overview · Retry") {
    OverviewView(session: PreviewOverviewRepository.session(), repository: PreviewOverviewRepository(fails: true), signOut: {})
}
#Preview("Overview · Accessibility") {
    OverviewView(session: PreviewOverviewRepository.session(), repository: PreviewOverviewRepository(), signOut: {})
        .environment(\.dynamicTypeSize, .accessibility3)
}
#endif
