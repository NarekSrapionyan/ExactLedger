import Foundation

/// Mobile presentation data assembled from existing report/settlement responses.
struct OverviewSummary: Sendable {
    let available: MoneyAmount
    let payable: MoneyAmount
    let reserved: MoneyAmount
    let escrow: MoneyAmount
    let confirmedPayouts: MoneyAmount
}

struct OverviewSnapshot: Sendable {
    let currency: LedgerCurrency
    let summary: OverviewSummary?
    let settlements: [SettlementListItem]
    let hasMoreSettlements: Bool
    let loadedAt: Date
}

struct OverviewAccess: Sendable {
    let canReadBalances: Bool
    let canReadSettlements: Bool
    let ownBalancesOnly: Bool
    let ownSettlementsOnly: Bool
    let roleLabel: String

    init(user: AuthenticatedUser) {
        let roles = Set(user.roles)
        let globalBalances = !roles.isDisjoint(with: ["FinanceOperator", "Auditor"])
        canReadBalances = globalBalances || roles.contains("Payee")
        canReadSettlements = !roles.isDisjoint(with: ["FinanceOperator", "Auditor", "ConfigurationAdministrator", "Integrator", "Payee"])
        ownBalancesOnly = roles.contains("Payee") && !globalBalances
        ownSettlementsOnly = roles.contains("Payee") && roles.isDisjoint(with: ["FinanceOperator", "Auditor", "ConfigurationAdministrator", "Integrator"])
        let labels = ["FinanceOperator": "Finance operator", "ConfigurationAdministrator": "Administrator"]
        roleLabel = user.roles.map { labels[$0] ?? $0 }.joined(separator: " · ")
    }
}
