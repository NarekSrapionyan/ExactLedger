import Foundation

enum SettlementFilter: String, CaseIterable, Identifiable, Sendable {
    case all, usd = "USD", jpy = "JPY", kwd = "KWD"
    var title: String { self == .all ? L10n.all : rawValue }
    var id: String { rawValue }
    var currency: LedgerCurrency? { LedgerCurrency(rawValue: rawValue) }
}
