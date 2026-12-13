import Foundation
import Alamofire

@MainActor
protocol EscrowAPIProviding {
    func escrowHolds(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> [EscrowHold]
    func releaseEscrow(id: UUID) async throws -> EscrowRelease
}

extension APIService: EscrowAPIProviding {
    func escrowHolds(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> [EscrowHold] {
        var query = [URLQueryItem(name: "offset", value: String(offset)), URLQueryItem(name: "limit", value: String(limit))]
        if let currency { query.append(URLQueryItem(name: "currency", value: currency.rawValue)) }
        return try await request("v1/escrow", queryItems: query)
    }

    func releaseEscrow(id: UUID) async throws -> EscrowRelease {
        try await request("v1/escrow/holds/\(id.uuidString)/release", method: .post)
    }
}
