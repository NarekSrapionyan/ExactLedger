import Foundation

enum FinancialExportKind: String, CaseIterable, Identifiable {
    case accountBalances = "account-balances", trialBalance = "trial-balance", journalRegister = "journal-register"
    case payeeStatement = "payee-statement", payoutInstructions = "payout-instructions", batchSummary = "batch-summary"
    var id: String { rawValue }
    var ledgerOnly: Bool { [.trialBalance, .journalRegister, .batchSummary].contains(self) }
    var title: String {
        switch self {
        case .accountBalances: L10n.accountBalances
        case .trialBalance: L10n.clearingTrialBalance
        case .journalRegister: L10n.clearingJournalRegister
        case .payeeStatement: L10n.clearingPayeeStatement
        case .payoutInstructions: L10n.payoutInstructions
        case .batchSummary: L10n.clearingBatchSummary
        }
    }
    static func allowed(for user: AuthenticatedUser) -> [Self] {
        if !Set(user.roles).isDisjoint(with: ["FinanceOperator", "Auditor"]) { return allCases }
        if user.roles.contains("Payee"), user.partyId != nil { return [.accountBalances, .payeeStatement, .payoutInstructions] }
        return []
    }
}
struct FinancialReportExport: Decodable, Identifiable {
    let id: UUID
    let kind: String
    let generatedAtUtc: Date
    let sha256: String
    let recordCount: Int
    let totals: [ReportCurrencyTotal]
    let downloadUrl: String
}
struct ReportExportForm {
    var kind: FinancialExportKind = .accountBalances
    var currency: LedgerCurrency = .usd
    var partyID = "", from = "", to = "", batchID = "", cutSequence = ""
    func filter(user: AuthenticatedUser) throws -> ReportFilter {
        let global = !Set(user.roles).isDisjoint(with: ["FinanceOperator", "Auditor"])
        guard FinancialExportKind.allowed(for: user).contains(kind) else { throw APIError.rejected(status: 403, problem: nil, retryAfter: nil) }
        func uuid(_ value: String) throws -> UUID? {
            if value.isEmpty { return nil }
            guard let id = UUID(uuidString: value) else { throw ConfigurationFormError.invalid(L10n.clearingFilters) }
            return id
        }
        func date(_ value: String) throws -> String? {
            if value.isEmpty { return nil }
            let f = DateFormatter(); f.locale = Locale(identifier: "en_US_POSIX"); f.timeZone = TimeZone(secondsFromGMT: 0); f.dateFormat = "yyyy-MM-dd"; f.isLenient = false
            guard let date = f.date(from: value), f.string(from: date) == value else { throw ConfigurationFormError.invalid(L10n.clearingDateFormat) }
            return value
        }
        let party = try kind.ledgerOnly ? nil : (global ? uuid(partyID) : user.partyId)
        if kind == .payeeStatement && party == nil { throw ConfigurationFormError.invalid(L10n.beneficiaryID) }
        let start = try kind == .accountBalances ? nil : date(from), end = try kind == .accountBalances ? nil : date(to)
        if let start, let end, start > end { throw ConfigurationFormError.invalid(L10n.clearingFilters) }
        var cut: Int64?
        if [.journalRegister, .trialBalance].contains(kind), !cutSequence.isEmpty {
            guard let value = Int64(cutSequence), value >= 0 else { throw ConfigurationFormError.invalid(L10n.clearingCutSequence) }
            cut = value
        }
        return try ReportFilter(currency: currency.rawValue, partyId: party, from: start, to: end, cutSequence: cut,
                                batchId: kind == .accountBalances ? nil : uuid(batchID))
    }
}
