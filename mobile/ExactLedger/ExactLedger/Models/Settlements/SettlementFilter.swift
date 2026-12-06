import Foundation

enum SettlementFilter: String, CaseIterable, Identifiable, Sendable {
    case all = "All", usd = "USD", jpy = "JPY", kwd = "KWD"
    var id: String { rawValue }
    var currency: LedgerCurrency? { LedgerCurrency(rawValue: rawValue) }
}
