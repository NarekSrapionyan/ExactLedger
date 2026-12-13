import Alamofire
import Foundation

@MainActor protocol ConfigurationAPIProviding {
    func configurationRules() async throws -> [StoredRuleVersion]
    func configurationProfiles() async throws -> [StoredProfileVersion]
    func configurationRegions() async throws -> [ConfigurationRegion]
    func configurationTypes() async throws -> [ConfigurationDeductionType]
    func configurationAccounts(offset: Int) async throws -> [ConfigurationAccount]
    func configurationParticipants(offset: Int) async throws -> [ConfigurationParticipant]
    func registerParticipant(_ request: RegisterParticipant) async throws -> ConfigurationParticipant
    func saveRule(_ content: SettlementRuleContent, id: UUID?) async throws -> StoredRuleVersion
    func saveProfile(_ content: SettlementProfileContent, id: UUID?) async throws -> StoredProfileVersion
    func validateConfiguration(_ kind: ConfigurationKind, id: UUID) async throws -> FixtureValidation
    func publishConfiguration(_ kind: ConfigurationKind, id: UUID) async throws
}
extension APIService: ConfigurationAPIProviding {
    func configurationRules() async throws -> [StoredRuleVersion] { try await request("v1/rules") }
    func configurationProfiles() async throws -> [StoredProfileVersion] { try await request("v1/fee-profiles") }
    func configurationRegions() async throws -> [ConfigurationRegion] { try await request("v1/regions") }
    func configurationTypes() async throws -> [ConfigurationDeductionType] { try await request("v1/deduction-types") }
    func configurationAccounts(offset: Int) async throws -> [ConfigurationAccount] {
        try await request("v1/accounts", queryItems: page(offset))
    }
    func configurationParticipants(offset: Int) async throws -> [ConfigurationParticipant] {
        try await request("v1/parties", queryItems: page(offset))
    }
    private func page(_ offset: Int) -> [URLQueryItem] {
        [URLQueryItem(name: "offset", value: String(offset)), URLQueryItem(name: "limit", value: "100")]
    }
    func registerParticipant(_ value: RegisterParticipant) async throws -> ConfigurationParticipant {
        try await request("v1/parties", method: .post, body: configurationBody(value))
    }
    func saveRule(_ content: SettlementRuleContent, id: UUID?) async throws -> StoredRuleVersion {
        try await request(ConfigurationKind.rule.path + (id.map { "/" + $0.uuidString } ?? ""), method: id == nil ? .post : .put, body: configurationBody(content))
    }
    func saveProfile(_ content: SettlementProfileContent, id: UUID?) async throws -> StoredProfileVersion {
        try await request(ConfigurationKind.profile.path + (id.map { "/" + $0.uuidString } ?? ""), method: id == nil ? .post : .put, body: configurationBody(content))
    }
    func validateConfiguration(_ kind: ConfigurationKind, id: UUID) async throws -> FixtureValidation {
        try await request(kind.path + "/" + id.uuidString + "/validate", method: .post)
    }
    func publishConfiguration(_ kind: ConfigurationKind, id: UUID) async throws {
        let _: EmptyAPIResponse = try await request(kind.path + "/" + id.uuidString + "/publish", method: .post)
    }
    private func configurationBody<T: Encodable>(_ value: T) throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(value)
    }
}
