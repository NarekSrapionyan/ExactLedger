import Alamofire
import Foundation

@MainActor protocol ClearingAPIProviding {
    func clearingBatches(offset: Int) async throws -> [ClearingBatch]
    func clearingBatch(id: UUID) async throws -> ClearingBatch
    func prepareClearing(_ value: PrepareClearingRequest) async throws -> PreparedClearing?
    func exportClearing(id: UUID) async throws -> ClearingBatch
    func downloadPayout(id: UUID) async throws -> APIDataResponse
    func simulateStatement(id: UUID) async throws -> APIDataResponse
    func confirmClearing(id: UUID, statement: Data) async throws -> ClearingBatch
}
extension APIService: ClearingAPIProviding {
    func clearingBatches(offset: Int) async throws -> [ClearingBatch] {
        try await request("v1/clearing-batches", queryItems: [URLQueryItem(name: "offset", value: String(offset)), URLQueryItem(name: "limit", value: "50")])
    }
    func clearingBatch(id: UUID) async throws -> ClearingBatch { try await request("v1/clearing-batches/" + id.uuidString) }
    func prepareClearing(_ value: PrepareClearingRequest) async throws -> PreparedClearing? {
        let response = try await rawRequest("v1/clearing-batches", method: .post, body: JSONEncoder().encode(value))
        if response.status == 204 { return nil }
        let batch = try Self.decoder().decode(ClearingBatch.self, from: response.data)
        return PreparedClearing(batch: batch, created: response.status == 201)
    }
    func exportClearing(id: UUID) async throws -> ClearingBatch { try await request("v1/clearing-batches/" + id.uuidString + "/export", method: .post) }
    func downloadPayout(id: UUID) async throws -> APIDataResponse {
        try await rawRequest("v1/clearing-batches/" + id.uuidString + "/export", accept: "text/csv")
    }
    func simulateStatement(id: UUID) async throws -> APIDataResponse {
        try await rawRequest("v1/clearing-batches/" + id.uuidString + "/simulate-statement", method: .post, accept: "text/csv")
    }
    func confirmClearing(id: UUID, statement: Data) async throws -> ClearingBatch {
        let result = try await rawRequest("v1/clearing-batches/" + id.uuidString + "/confirm-simulated", method: .post, body: statement, contentType: "text/csv; charset=utf-8")
        return try Self.decoder().decode(ClearingBatch.self, from: result.data)
    }
}
