import Foundation

@MainActor
protocol ReportsAPIProviding {
    func report(_ kind: ReportKind, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportResponse
}

extension APIService: ReportsAPIProviding {
    func report(_ kind: ReportKind, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportResponse {
        try await request("v1/reports/\(kind.rawValue)", queryItems: [
            URLQueryItem(name: "currency", value: currency.rawValue),
            URLQueryItem(name: "offset", value: String(offset)), URLQueryItem(name: "limit", value: String(limit))
        ])
    }
}
