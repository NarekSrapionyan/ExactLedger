import Foundation

struct StatementEntry: Identifiable, Sendable {
    let id: String
    let event: String
    let postedAt: Date
    let accountType: String
    let partyId: UUID
    let journalEntryId: UUID?
    let accountId: UUID?
    let amounts: [String: MoneyAmount]
    static let totalColumns = ["grossAllocation", "deductions", "heldEscrow", "releasedEscrow", "reserved", "confirmedPayouts"]
    static let moneyColumns = ["debit", "credit"] + totalColumns
    static let columns = ["id", "event", "postedAtUtc", "journalEntryId", "accountId", "accountType", "partyId", "currency"] + moneyColumns
    static func label(_ key: String) -> String {
        switch key {
        case "grossAllocation": "Gross allocations"
        case "heldEscrow": "Net escrow movement"
        case "releasedEscrow": "Escrow released"
        case "confirmedPayouts": "Confirmed payouts"
        default: key.capitalized
        }
    }
}

struct StatementPage: Sendable {
    let records: [StatementEntry]
    let recordCount: Int
    let totals: [String: MoneyAmount]
}
