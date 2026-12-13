import Foundation

@MainActor protocol StatementsAPIProviding {
    func statement(partyId: UUID, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportResponse
}

extension APIService: StatementsAPIProviding {
    func statement(partyId: UUID, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportResponse {
        try await request("v1/payees/\(partyId.uuidString)/statement", queryItems: [
            URLQueryItem(name: "currency", value: currency.rawValue),
            URLQueryItem(name: "offset", value: String(offset)), URLQueryItem(name: "limit", value: String(limit))
        ])
    }
}
