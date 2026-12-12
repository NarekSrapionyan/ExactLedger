import Foundation

@MainActor protocol ConfigurationRepositoryProviding {
    func load() async throws -> ConfigurationCatalog
    func save(_ draft: ConfigurationDraft, id: UUID?) async throws -> ConfigurationVersion
    func validate(_ version: ConfigurationVersion) async throws
    func publish(_ version: ConfigurationVersion) async throws
    func register(_ participant: RegisterParticipant) async throws -> ConfigurationParticipant
}
@MainActor final class ConfigurationRepository: ConfigurationRepositoryProviding {
    private let apiService: any ConfigurationAPIProviding
    init(apiService: any ConfigurationAPIProviding) { self.apiService = apiService }
    func load() async throws -> ConfigurationCatalog {
        async let rules = apiService.configurationRules()
        async let profiles = apiService.configurationProfiles()
        async let regions = apiService.configurationRegions()
        async let types = apiService.configurationTypes()
        var accounts: [ConfigurationAccount] = [], participants: [ConfigurationParticipant] = []
        while true {
            try Task.checkCancellation()
            let page = try await apiService.configurationAccounts(offset: accounts.count)
            accounts += page
            if page.count < 100 { break }
        }
        while true {
            try Task.checkCancellation()
            let page = try await apiService.configurationParticipants(offset: participants.count)
            participants += page
            if page.count < 100 { break }
        }
        return try await ConfigurationCatalog(versions: rules.map(ConfigurationVersion.rule) + profiles.map(ConfigurationVersion.profile), regions: regions, types: types, accounts: accounts, participants: participants)
    }
    func save(_ draft: ConfigurationDraft, id: UUID?) async throws -> ConfigurationVersion {
        let versions: [ConfigurationVersion]
        switch draft.kind {
        case .rule: versions = try await apiService.configurationRules().map(ConfigurationVersion.rule)
        case .profile: versions = try await apiService.configurationProfiles().map(ConfigurationVersion.profile)
        }
        if let id {
            guard let existing = versions.first(where: { $0.id == id }), !existing.published,
                  existing.stableID == draft.stableID, existing.number == draft.version else { throw ConfigurationFormError.readOnly }
        }
        try Self.checkInterval(draft, versions: versions)
        switch draft.kind {
        case .rule: return .rule(try await apiService.saveRule(draft.ruleContent(), id: id))
        case .profile: return .profile(try await apiService.saveProfile(draft.profileContent(), id: id))
        }
    }
    /// Server publication repeats these checks atomically, including any concurrent edits.
    static func checkInterval(_ draft: ConfigurationDraft, versions: [ConfigurationVersion]) throws {
        try draft.check()
        let published = versions.filter { $0.kind == draft.kind && $0.published }
        let previous = published.filter { $0.stableID == draft.stableID }.max { $0.number < $1.number }
        guard draft.version == (previous?.number ?? 0) + 1,
              previous == nil || draft.effectiveFrom == previous?.end else { throw ConfigurationFormError.interval }
        if let previous {
            let old = ConfigurationDraft(version: previous)
            let keys: [ConfigurationField] = draft.kind == .rule ? [.regionCode, .deductionTypeCode] : [.clientId, .corporateCode]
            guard old.currency == draft.currency, keys.allSatisfy({ old.values[$0] == draft.values[$0] }) else { throw ConfigurationFormError.interval }
        }
        for record in published where record.start < draft.effectiveTo && draft.effectiveFrom < record.end {
            let old = ConfigurationDraft(version: record)
            let overlaps: Bool
            if draft.kind == .rule {
                overlaps = old.values[.regionCode] == draft.values[.regionCode] &&
                    (old.values[.deductionTypeCode] == draft.values[.deductionTypeCode] || Int(old.values[.sequence] ?? "") == Int(draft.values[.sequence] ?? ""))
            } else {
                overlaps = old.values[.clientId] == draft.values[.clientId] && old.values[.corporateCode] == draft.values[.corporateCode] && old.currency == draft.currency
            }
            if overlaps { throw ConfigurationFormError.interval }
        }
    }
    func validate(_ version: ConfigurationVersion) async throws {
        guard !version.published else { throw ConfigurationFormError.readOnly }
        guard try await apiService.validateConfiguration(version.kind, id: version.id).passed else { throw ConfigurationFormError.invalid(L10n.adminFixtures) }
    }
    func publish(_ version: ConfigurationVersion) async throws {
        guard !version.published else { throw ConfigurationFormError.readOnly }
        // Never rely on a stale UI validation flag. Publish also validates atomically on the server.
        try await validate(version)
        try await apiService.publishConfiguration(version.kind, id: version.id)
    }
    func register(_ participant: RegisterParticipant) async throws -> ConfigurationParticipant {
        try await apiService.registerParticipant(participant)
    }
}
