import Foundation

enum ReportKind: String, CaseIterable, Identifiable, Sendable {
    var id: String { rawValue }
    var title: String { self == .accountBalances ? L10n.accountBalances : L10n.payoutInstructions }
    var symbol: String { self == .accountBalances ? "building.columns" : "arrow.up.right.circle" }
    var totalColumns: [String] { self == .accountBalances ? ["debit", "credit", "reserved"] : ["amount", "reserved", "paid"] }
    var moneyColumns: [String] { self == .accountBalances ? ["debit", "credit", "balance", "reserved", "available"] : ["amount", "reserved", "paid"] }
    var identityColumn: String { self == .accountBalances ? "accountId" : "instructionId" }
    case accountBalances = "account-balances", payoutInstructions = "payout-instructions"
}

struct ReportFilter: Codable, Equatable, Sendable {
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
        case "accountId": L10n.accountID
        case "partyId": L10n.beneficiaryID
        case "accountType": L10n.accountType
        case "instructionId": L10n.instructionID
        case "batchId": L10n.batchID
        case "businessDate": L10n.businessDate
        case "paid": L10n.confirmedPayouts
        case "debit": L10n.debit
        case "credit": L10n.credit
        case "reserved": L10n.reserved
        case "amount": L10n.amount
        case "available": L10n.available
        case "balance": L10n.balance
        case "currency": L10n.currency
        case "reference": L10n.reference
        default: column
        }
    }
}
