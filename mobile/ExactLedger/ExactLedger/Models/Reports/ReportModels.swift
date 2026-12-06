import Foundation

enum ReportKind: String, CaseIterable, Identifiable, Sendable {
    var id: String { rawValue }
    var title: String { self == .accountBalances ? "Account balances" : "Payout instructions" }
    var symbol: String { self == .accountBalances ? "building.columns" : "arrow.up.right.circle" }
    var totalColumns: [String] { self == .accountBalances ? ["debit", "credit", "reserved"] : ["amount", "reserved", "paid"] }
    var moneyColumns: [String] { self == .accountBalances ? ["debit", "credit", "balance", "reserved", "available"] : ["amount", "reserved", "paid"] }
    var identityColumn: String { self == .accountBalances ? "accountId" : "instructionId" }
    case accountBalances = "account-balances", payoutInstructions = "payout-instructions"
}

struct ReportFilter: Decodable, Sendable {
    let currency: String?
    let partyId: UUID?
    let from: String?
    let to: String?
    let cutSequence: Int64?
    let batchId: UUID?
}

struct ReportResponse: Decodable, Sendable {
    let kind: String
    let filter: ReportFilter
    let columns: [String]
    let rows: [[String: String]]
    let recordCount: Int
    let offset: Int
    let limit: Int
    let totals: [ReportCurrencyTotal]
}

struct ReportCurrencyTotal: Decodable, Sendable {
    let currency: LedgerCurrency
    let amounts: [String: String]
}

struct AccountBalanceRow: Sendable {
    let id: UUID
    let type: String
    let balance: MoneyAmount
    let reserved: MoneyAmount
    let available: MoneyAmount

    init(row: [String: String], currency: LedgerCurrency) throws {
        guard row["currency"] == currency.rawValue,
              let id = row["accountId"].flatMap(UUID.init(uuidString:)),
              let type = row["accountType"], ["Payable", "Escrow", "Revenue", "Clearing"].contains(type),
              let balance = row["balance"], let reserved = row["reserved"], let available = row["available"] else {
            throw APIError.invalidResponse
        }
        self.id = id
        self.type = type
        self.balance = try MoneyAmount(amount: balance, currency: currency)
        self.reserved = try MoneyAmount(amount: reserved, currency: currency)
        self.available = try MoneyAmount(amount: available, currency: currency)
    }
}

struct ReportRecord: Identifiable, Sendable {
    let id: UUID
    let values: [String: String]
}

struct ReportPage: Sendable {
    let columns: [String]
    let records: [ReportRecord]
    let recordCount: Int
    let totals: [String: MoneyAmount]
}

extension ReportKind {
    static func label(_ column: String) -> String {
        switch column {
        case "accountId": "Account ID"
        case "partyId": "Beneficiary ID"
        case "accountType": "Account type"
        case "instructionId": "Instruction ID"
        case "batchId": "Batch ID"
        case "businessDate": "Business date"
        case "paid": "Confirmed payouts"
        default: column.capitalized
        }
    }
}
