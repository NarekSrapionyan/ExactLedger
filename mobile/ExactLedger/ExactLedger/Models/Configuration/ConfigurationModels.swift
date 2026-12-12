import Foundation

struct ConfigurationRegion: Decodable, Identifiable { let code, name: String; var id: String { code } }
struct ConfigurationDeductionType: Decodable, Identifiable { let code, name, description: String; var id: String { code } }
struct ConfigurationParticipant: Decodable, Identifiable {
    let id: UUID
    let name, status: String
    let payoutEligible: Bool
}
struct RegisterParticipant: Encodable {
    let id: UUID
    let name: String
    let payoutEligible: Bool
}
struct ConfigurationAccount: Decodable, Identifiable {
    let id: UUID
    let code, type: String
    let currency: LedgerCurrency
    let partyId: UUID?
    let status: String
}
struct FixtureValidation: Decodable { let passed: Bool }
struct EmptyAPIResponse: Decodable {}
enum ConfigurationKind: String, CaseIterable, Identifiable {
    case rule, profile
    var id: String { rawValue }
    var title: String { self == .rule ? L10n.adminRules : L10n.adminProfiles }
    var path: String { self == .rule ? "v1/rules" : "v1/fee-profiles" }
}
enum ConfigurationVersion: Identifiable {
    case rule(StoredRuleVersion), profile(StoredProfileVersion)
    var id: UUID { switch self { case .rule(let v): v.id; case .profile(let v): v.id } }
    var kind: ConfigurationKind { switch self { case .rule: .rule; case .profile: .profile } }
    var published: Bool { switch self { case .rule(let v): v.publishedAtUtc != nil; case .profile(let v): v.publishedAtUtc != nil } }
    var stableID: UUID { switch self { case .rule(let v): v.content.ruleId; case .profile(let v): v.content.profileId } }
    var number: Int { switch self { case .rule(let v): v.content.version; case .profile(let v): v.content.version } }
    var start: Date { switch self { case .rule(let v): v.content.effectiveFrom; case .profile(let v): v.content.effectiveFrom } }
    var end: Date { switch self { case .rule(let v): v.content.effectiveTo; case .profile(let v): v.content.effectiveTo } }
    var title: String { switch self { case .rule(let v): v.content.regionCode + " · " + v.content.deductionTypeCode; case .profile(let v): v.content.clientId + " · " + v.content.corporateCode } }
}
struct ConfigurationCatalog {
    var versions: [ConfigurationVersion] = []
    var regions: [ConfigurationRegion] = []
    var types: [ConfigurationDeductionType] = []
    var accounts: [ConfigurationAccount] = []
    var participants: [ConfigurationParticipant] = []
}
struct ConfigurationAccess {
    let canRead: Bool
    let canManage: Bool
    init(user: AuthenticatedUser) {
        canManage = user.roles.contains("ConfigurationAdministrator")
        canRead = canManage || user.roles.contains("Auditor")
    }
}
enum ConfigurationFormError: LocalizedError {
    case invalid(String), readOnly, interval
    var errorDescription: String? {
        switch self {
        case .invalid(let field): L10n.adminCheckField + " " + field
        case .readOnly: L10n.adminReadOnly
        case .interval: L10n.adminIntervalError
        }
    }
}
func configurationErrorMessage(_ error: Error) -> String {
    if case APIError.rejected(let status, let problem, _) = error {
        if status == 403 || status == 401 { return error.localizedDescription }
        switch problem?.code {
        case "FIXTURE_FAILED": return L10n.adminFixtureFailed
        case "INVALID_ACCOUNT_MAPPING": return L10n.adminInvalidAccount
        case "CONFIGURATION_CONFLICT": return L10n.adminConflict
        default: break
        }
        let fields = problem?.errors?.sorted(by: { $0.key < $1.key }).flatMap { key, values in values.map { key + ": " + $0 } } ?? []
        let messages = [problem?.message, fields.isEmpty ? nil : fields.joined(separator: "\n")].compactMap { $0 }
        if !messages.isEmpty { return messages.joined(separator: "\n") }
        if status == 409 { return L10n.adminConflict }
        if status == 404 { return L10n.adminMissing }
    }
    return error.localizedDescription
}
