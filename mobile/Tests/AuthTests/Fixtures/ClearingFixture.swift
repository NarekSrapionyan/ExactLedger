import Foundation
import CryptoKit
@testable import AuthTestSupport

@MainActor enum ClearingFixture {
    static let id = UUID(uuidString: "50000000-0000-0000-0000-000000000001")!
    static let payout = Data("reference,currency,amount\r\nREF-1,USD,12.34\r\n".utf8)
    static let statement = Data("reference,currency,amount,source\r\nREF-1,USD,12.34,SYNTHETIC\r\n".utf8)
    static func hash(_ data: Data) -> String { SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined() }
    static func csv(_ data: Data) -> APIDataResponse { APIDataResponse(data: data, status: 200, contentType: "text/csv; charset=utf-8", sha256: hash(data)) }
    static func data(_ state: ClearingState) throws -> Data {
        let total: [String: Any] = ["amount": "12.34", "currency": "USD"]
        var value: [String: Any] = ["id": id.uuidString, "businessDate": "2026-12-12", "currency": "USD", "state": state.rawValue,
            "cutAtUtc": "2026-12-12T00:00:00Z", "cutSequence": 4, "entryCount": 1, "total": total,
            "instructions": [["id": "60000000-0000-0000-0000-000000000001", "reference": "REF-1", "partyId": "70000000-0000-0000-0000-000000000001", "amount": total]]]
        if state != .prepared { value["export"] = ["sha256": hash(payout), "recordCount": 1, "total": total, "generatedAtUtc": "2026-12-12T00:01:00Z"] }
        if state == .confirmed { value["confirmation"] = ["statementSha256": hash(statement), "instructionCount": 1, "total": total, "confirmedAtUtc": "2026-12-12T00:02:00Z"] }
        return try JSONSerialization.data(withJSONObject: value)
    }
    static func batch(_ state: ClearingState) throws -> ClearingBatch { try APIService.decoder().decode(ClearingBatch.self, from: data(state)) }
}
