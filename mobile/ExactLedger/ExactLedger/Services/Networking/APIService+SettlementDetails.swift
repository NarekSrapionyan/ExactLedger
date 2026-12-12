import Foundation

@MainActor protocol SettlementDetailAPIProviding {
    func settlementDetail(id: UUID) async throws -> SettlementDetail
    func settlementTrace(id: UUID) async throws -> SettlementDetail
}
extension APIService: SettlementDetailAPIProviding {
    func settlementDetail(id: UUID) async throws -> SettlementDetail {
        try await request("v1/settlements/\(id.uuidString)")
    }
    func settlementTrace(id: UUID) async throws -> SettlementDetail {
        try await request("v1/settlements/\(id.uuidString)/trace")
    }
}
