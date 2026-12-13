import Foundation

@MainActor
protocol SettlementsAPIProviding {
    func settlements(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> SettlementPage
}

extension APIService: SettlementsAPIProviding {
    func settlements(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> SettlementPage {
        var query = [
            URLQueryItem(name: "offset", value: String(offset)), URLQueryItem(name: "limit", value: String(limit))
        ]
        if let currency { query.append(URLQueryItem(name: "currency", value: currency.rawValue)) }
        return try await request("v1/settlements", queryItems: query)
    }
}
