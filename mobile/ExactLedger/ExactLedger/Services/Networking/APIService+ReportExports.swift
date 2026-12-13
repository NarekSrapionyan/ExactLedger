import Alamofire
import Foundation

@MainActor protocol ReportExportAPIProviding {
    func createReportExport(kind: FinancialExportKind, filter: ReportFilter, key: String) async throws -> FinancialReportExport
    func downloadReportExport(id: UUID) async throws -> APIDataResponse
}
extension APIService: ReportExportAPIProviding {
    func createReportExport(kind: FinancialExportKind, filter: ReportFilter, key: String) async throws -> FinancialReportExport {
        let response = try await rawRequest("v1/reports/" + kind.rawValue + "/exports", method: .post,
                                            body: JSONEncoder().encode(filter), idempotencyKey: key)
        return try Self.decoder().decode(FinancialReportExport.self, from: response.data)
    }
    func downloadReportExport(id: UUID) async throws -> APIDataResponse {
        // Construct a same-origin authenticated route; never follow a server-supplied download URL.
        try await rawRequest("v1/reports/exports/" + id.uuidString + "/download", accept: "text/csv")
    }
}
