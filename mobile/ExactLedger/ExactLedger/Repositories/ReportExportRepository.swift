import Foundation
import CryptoKit

@MainActor protocol ReportExportRepositoryProviding {
    func create(kind: FinancialExportKind, filter: ReportFilter, userID: String) async throws -> FinancialReportExport
    func download(_ export: FinancialReportExport) async throws -> CSVArtifact
    func beginNew(kind: FinancialExportKind, filter: ReportFilter, userID: String) throws
}
/// Persist the command key before sending. Relaunching or revisiting a failed command reuses it.
@MainActor final class ReportExportRepository: ReportExportRepositoryProviding {
    private let apiService: any ReportExportAPIProviding
    private let defaults: UserDefaults
    private let serverScope: String
    init(apiService: any ReportExportAPIProviding, defaults: UserDefaults = .standard, serverScope: String) {
        self.apiService = apiService; self.defaults = defaults; self.serverScope = serverScope
    }
    private func storageKey(kind: FinancialExportKind, filter: ReportFilter, userID: String) throws -> String {
        let encoder = JSONEncoder(); encoder.outputFormatting = .sortedKeys
        let bytes = try encoder.encode(filter)
        let scope = try encoder.encode([serverScope, userID, kind.rawValue])
        let hash = SHA256.hash(data: scope + bytes).map { String(format: "%02x", $0) }.joined()
        return "reportExport.command." + hash
    }
    func beginNew(kind: FinancialExportKind, filter: ReportFilter, userID: String) throws {
        defaults.set(UUID().uuidString, forKey: try storageKey(kind: kind, filter: filter, userID: userID))
    }
    func create(kind: FinancialExportKind, filter: ReportFilter, userID: String) async throws -> FinancialReportExport {
        let storage = try storageKey(kind: kind, filter: filter, userID: userID)
        let key = defaults.string(forKey: storage) ?? UUID().uuidString
        defaults.set(key, forKey: storage)
        let result = try await apiService.createReportExport(kind: kind, filter: filter, key: key)
        guard result.kind == kind.rawValue, result.recordCount >= 0 else { throw APIError.invalidResponse }
        for total in result.totals {
            if let requested = filter.currency, total.currency.rawValue != requested { throw APIError.invalidResponse }
            for amount in total.amounts.values { _ = try MoneyAmount(amount: amount, currency: total.currency) }
        }
        return result
    }
    func download(_ export: FinancialReportExport) async throws -> CSVArtifact {
        try CSVArtifact(filename: export.kind + "-" + export.id.uuidString + ".csv", response: await apiService.downloadReportExport(id: export.id), expectedHash: export.sha256)
    }
}
