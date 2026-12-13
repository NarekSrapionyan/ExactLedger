import Foundation

struct SettlementPage: Decodable, Sendable {
    let items: [SettlementListItem]
    let offset: Int
    let limit: Int
    let hasMore: Bool
}

struct SettlementListItem: Decodable, Identifiable, Sendable {
    let id: UUID
    let postedAtUtc: Date
    let currency: LedgerCurrency
    let gross: MoneyAmount?
    let clientId: String?
    let tradeId: String?
    let allocations: [OwnAllocation]?
}

struct OwnAllocation: Decodable, Sendable {
    let component: String
    let amount: MoneyAmount
}
