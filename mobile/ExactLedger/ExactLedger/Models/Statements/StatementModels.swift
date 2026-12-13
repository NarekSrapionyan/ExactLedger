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
        case "grossAllocation": L10n.grossAllocations
        case "heldEscrow": L10n.netEscrowMovement
        case "releasedEscrow": L10n.escrowReleased
        case "confirmedPayouts": L10n.confirmedPayouts
        case "debit": L10n.debit
        case "credit": L10n.credit
        case "reserved": L10n.reserved
        case "deductions": L10n.deductions
        default: key
        }
    }
}

struct StatementPage: Sendable {
    let records: [StatementEntry]
    let recordCount: Int
    let totals: [String: MoneyAmount]
}
