import Foundation
import CryptoKit

struct ClearingAccess {
    let canRun: Bool
    let canConfirm: Bool
    init(user: AuthenticatedUser) {
        canRun = !Set(user.roles).isDisjoint(with: ["FinanceOperator", "Scheduler"])
        canConfirm = user.roles.contains("FinanceOperator")
    }
}
enum ClearingState: String, Decodable { case prepared = "Prepared", exported = "Exported", confirmed = "Confirmed"
    var title: String { switch self { case .prepared: L10n.clearingPrepared; case .exported: L10n.clearingExported; case .confirmed: L10n.clearingConfirmed } }
}
struct ClearingInstruction: Decodable, Identifiable {
    let id: UUID
    let reference: String
    let partyId: UUID
    let amount: MoneyAmount
}
struct ClearingExportMetadata: Decodable {
    let sha256: String
    let recordCount: Int
    let total: MoneyAmount
    let generatedAtUtc: Date
}
struct ClearingConfirmationMetadata: Decodable {
    let statementSha256: String
    let instructionCount: Int
    let total: MoneyAmount
    let confirmedAtUtc: Date
}
struct ClearingBatch: Decodable, Identifiable {
    let id: UUID
    let businessDate: String
    let currency: LedgerCurrency
    let state: ClearingState
    let cutAtUtc: Date
    let cutSequence: Int64
    let entryCount: Int
    let total: MoneyAmount
    let instructions: [ClearingInstruction]
    let export: ClearingExportMetadata?
    let confirmation: ClearingConfirmationMetadata?
    var reserved: MoneyAmount { state == .confirmed ? .zero(currency) : total }
    var paid: MoneyAmount { confirmation?.total ?? .zero(currency) }
}
struct PrepareClearingRequest: Codable, Equatable {
    let businessDate: String
    let currency: LedgerCurrency
}
struct CSVArtifact: Identifiable, Sendable {
    let id = UUID()
    let filename: String
    let data: Data
    let sha256: String
    init(filename: String, response: APIDataResponse, expectedHash: String? = nil) throws {
        guard response.contentType?.lowercased().split(separator: ";").first?.trimmingCharacters(in: .whitespaces) == "text/csv",
              !response.data.isEmpty, String(data: response.data, encoding: .utf8) != nil else { throw APIError.invalidResponse }
        let hash = SHA256.hash(data: response.data).map { String(format: "%02x", $0) }.joined()
        guard let advertised = expectedHash ?? response.sha256, hash == advertised.lowercased(),
              response.sha256 == nil || response.sha256?.lowercased() == hash else { throw APIError.invalidResponse }
        self.filename = filename; data = response.data; sha256 = hash
    }
}
func clearingErrorMessage(_ error: Error) -> String {
    guard case APIError.rejected(_, let problem, _) = error else { return error.localizedDescription }
    let text: String
    switch problem?.code {
    case "STATEMENT_MISMATCH": text = L10n.clearingMismatch
    case "STATEMENT_CONFLICT": text = L10n.clearingStatementConflict
    case "STATEMENT_INVALID": text = L10n.clearingInvalidStatement
    case "BATCH_NOT_EXPORTED": text = L10n.clearingNotExported
    case "UNCONFIRMED_BATCH_EXISTS": text = L10n.clearingUnconfirmedExists
    case "INVALID_BUSINESS_DATE": text = L10n.clearingInvalidDate
    case "EXPORT_KEY_CONFLICT", "IDEMPOTENCY_CONFLICT", "IDEMPOTENCY_KEY_REUSED": text = L10n.clearingExportConflict
    default: text = configurationErrorMessage(error)
    }
    var messages = [text]
    for detail in problem?.details ?? [] {
        var parts = [detail.code]
        if detail.line > 0 { parts.append(L10n.clearingLine + " " + String(detail.line)) }
        if let subject = detail.subject { parts.append(subject) }
        messages.append(parts.joined(separator: " · "))
    }
    return messages.joined(separator: "\n")
}
