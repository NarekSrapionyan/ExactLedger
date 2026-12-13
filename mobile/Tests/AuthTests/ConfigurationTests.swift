import Foundation
import Testing
@testable import AuthTestSupport

@MainActor private final class ConfigurationStub: ConfigurationAPIProviding {
    var rules: [StoredRuleVersion] = []
    var profiles: [StoredProfileVersion] = []
    var passed = true
    var saveCount = 0, validateCount = 0, publishCount = 0
    var failPublish = false, failRegistration = false
    var requests: [RegisterParticipant] = []
    var accountOffsets: [Int] = [], participantOffsets: [Int] = []
    func configurationRules() async throws -> [StoredRuleVersion] { rules }
    func configurationProfiles() async throws -> [StoredProfileVersion] { profiles }
    func configurationRegions() async throws -> [ConfigurationRegion] { [] }
    func configurationTypes() async throws -> [ConfigurationDeductionType] { [] }
    func configurationAccounts(offset: Int) async throws -> [ConfigurationAccount] {
        accountOffsets.append(offset)
        return offset == 0 ? (0..<100).map { _ in ConfigurationAccount(id: UUID(), code: "TEST", type: "Payable", currency: .usd, partyId: nil, status: "Active") } : []
    }
    func configurationParticipants(offset: Int) async throws -> [ConfigurationParticipant] {
        participantOffsets.append(offset); return []
    }
    func registerParticipant(_ request: RegisterParticipant) async throws -> ConfigurationParticipant {
        requests.append(request)
        if failRegistration { throw APIError.transport }
        return ConfigurationParticipant(id: request.id, name: request.name, status: "Active", payoutEligible: request.payoutEligible)
    }
    func saveRule(_ content: SettlementRuleContent, id: UUID?) async throws -> StoredRuleVersion {
        saveCount += 1
        let result = StoredRuleVersion(id: id ?? UUID(), content: content, publishedBy: nil, publishedAtUtc: nil)
        rules.removeAll { $0.id == result.id }; rules.append(result); return result
    }
    func saveProfile(_ content: SettlementProfileContent, id: UUID?) async throws -> StoredProfileVersion {
        saveCount += 1
        let result = StoredProfileVersion(id: id ?? UUID(), content: content, publishedBy: nil, publishedAtUtc: nil)
        profiles.removeAll { $0.id == result.id }; profiles.append(result); return result
    }
    func validateConfiguration(_ kind: ConfigurationKind, id: UUID) async throws -> FixtureValidation { validateCount += 1; return FixtureValidation(passed: passed) }
    func publishConfiguration(_ kind: ConfigurationKind, id: UUID) async throws {
        publishCount += 1
        if failPublish { throw APIError.rejected(status: 403, problem: nil, retryAfter: nil) }
    }
}

@MainActor struct ConfigurationTests {
    func draft(_ kind: ConfigurationKind = .rule) throws -> ConfigurationDraft {
        guard case .full(let full) = try SettlementDetailFixture.decode(SettlementDetailFixture.full) else { throw APIError.invalidResponse }
        var draft = ConfigurationDraft(version: kind == .rule ? .rule(full.snapshot.rules[0]) : .profile(full.snapshot.profile))
        draft.version = 1
        draft.fixtures = [ConfigurationFixtureDraft(values: [.note: "Synthetic boundary fixture", .gross: "100", .share: "80", .expectedDeduction: "1", .expectedCommission: "10", .expectedProcessor: "3", .expectedEscrow: "8", .expectedPayable: "72"])]
        return draft
    }
    @Test func exactMoneyAndRateBoundaries() throws {
        var form = try draft(.profile)
        form.values[.processorFixed] = "0001.2"
        #expect(try form.profileContent().processorFixed.amount == "1.20")
        form.values[.commissionRateUnits] = "100000000"
        #expect(try form.profileContent().commissionRateUnits == 100_000_000)
        form.values[.commissionRateUnits] = "100000001"
        #expect(throws: (any Error).self) { try form.profileContent() }
        form.values[.commissionRateUnits] = "0"
        form.values[.processorFixed] = "1.001"
        #expect(throws: (any Error).self) { try form.profileContent() }
        form.values[.processorFixed] = "1000000000"
        #expect(throws: (any Error).self) { try form.profileContent() }
        form.currency = .jpy; form.values[.processorFixed] = "1.0"
        #expect(throws: (any Error).self) { try form.money(.processorFixed) }
        form.currency = .kwd; form.values[.processorFixed] = "1.001"
        #expect(try form.money(.processorFixed).amount == "1.001")
        form.values[.processorFixed] = "-1"
        #expect(throws: (any Error).self) { try form.money(.processorFixed) }
    }
    @Test func floorCapFixturesAndFiniteIntervalValidation() throws {
        var form = try draft(.profile)
        form.values[.processorFloor] = "11"; form.values[.processorCap] = "10"
        #expect(throws: (any Error).self) { try form.profileContent() }
        form.values[.processorFloor] = "10"
        #expect(try form.profileContent().processorFloor?.amount == "10.00")
        form.values[.processorFloor] = ""; form.values[.processorCap] = ""
        #expect(try form.profileContent().processorCap == nil)
        form.fixtures = []
        #expect(throws: (any Error).self) { try form.profileContent() }
        form = try draft(); form.effectiveTo = form.effectiveFrom
        #expect(throws: (any Error).self) { try form.ruleContent() }
    }
    @Test func replacementMustBeAdjacentConsecutiveAndStable() throws {
        let first = try draft()
        let published = ConfigurationVersion.rule(StoredRuleVersion(id: UUID(), content: try first.ruleContent(), publishedBy: "admin", publishedAtUtc: Date()))
        let vm = ConfigurationEditorViewModel(kind: .rule, record: published, replacement: true, catalog: ConfigurationCatalog(), canManage: true, repository: ConfigurationRepository(apiService: ConfigurationStub()))
        #expect(vm.draft.version == 2 && vm.draft.effectiveFrom == published.end && vm.record == nil)
        try ConfigurationRepository.checkInterval(vm.draft, versions: [published])
        var replacement = vm.draft
        replacement.effectiveFrom = published.end.addingTimeInterval(-1)
        #expect(throws: (any Error).self) { try ConfigurationRepository.checkInterval(replacement, versions: [published]) }
        replacement.effectiveFrom = published.end.addingTimeInterval(1)
        #expect(throws: (any Error).self) { try ConfigurationRepository.checkInterval(replacement, versions: [published]) }
        replacement = vm.draft; replacement.version = 3
        #expect(throws: (any Error).self) { try ConfigurationRepository.checkInterval(replacement, versions: [published]) }
        replacement = vm.draft; replacement.values[.regionCode] = "OTHER"
        #expect(throws: (any Error).self) { try ConfigurationRepository.checkInterval(replacement, versions: [published]) }
        replacement = first; replacement.stableID = UUID()
        #expect(throws: (any Error).self) { try ConfigurationRepository.checkInterval(replacement, versions: [published]) }
    }
    @Test func saveValidateEditAndPublishGates() async throws {
        for kind in ConfigurationKind.allCases {
            let api = ConfigurationStub()
            let vm = ConfigurationEditorViewModel(kind: kind, catalog: ConfigurationCatalog(), canManage: true, repository: ConfigurationRepository(apiService: api))
            vm.draft = try draft(kind)
            await vm.publish(); #expect(api.publishCount == 0)
            await vm.save(); #expect(vm.saved && vm.record != nil)
            api.passed = false
            await vm.validate(); await vm.publish()
            #expect(!vm.validated && api.publishCount == 0 && vm.error != nil)
            api.passed = true
            await vm.validate(); #expect(vm.validated)
            vm.draft.values[.sourceNote] = "Edited fixture source"
            #expect(!vm.validated && !vm.saved)
            await vm.publish(); #expect(api.publishCount == 0)
            await vm.save(); await vm.validate()
            api.failPublish = true; await vm.publish()
            #expect(!vm.completed && !vm.validated && vm.error == L10n.youDoNotHavePermissionToPerformThisAction)
            api.failPublish = false; await vm.validate(); await vm.publish()
            #expect(vm.completed && vm.readOnly && vm.message == L10n.adminPublishedSuccess)
        }
    }
    @Test func publishedAndUnauthorizedVersionsCannotMutate() async throws {
        let api = ConfigurationStub(), repo = ConfigurationRepository(apiService: ConfigurationStub())
        let published = StoredRuleVersion(id: UUID(), content: try draft().ruleContent(), publishedBy: "admin", publishedAtUtc: Date())
        api.rules = [published]
        let repository = ConfigurationRepository(apiService: api)
        await #expect(throws: (any Error).self) { try await repository.save(ConfigurationDraft(version: .rule(published)), id: published.id) }
        await #expect(throws: (any Error).self) { try await repository.publish(.rule(published)) }
        let vm = ConfigurationEditorViewModel(kind: .rule, record: .rule(published), catalog: ConfigurationCatalog(), canManage: true, repository: repository)
        await vm.save(); await vm.validate(); await vm.publish()
        #expect(api.saveCount == 0 && api.validateCount == 0 && api.publishCount == 0)
        let auditor = ConfigurationEditorViewModel(kind: .rule, catalog: ConfigurationCatalog(), canManage: false, repository: repo)
        auditor.draft = try draft(); await auditor.save()
        #expect(auditor.record == nil && auditor.readOnly)
        #expect(ConfigurationAccess(user: SettlementDetailFixture.user(["Auditor"])).canRead)
        #expect(!ConfigurationAccess(user: SettlementDetailFixture.user(["Auditor"])).canManage)
        #expect(!ConfigurationAccess(user: SettlementDetailFixture.user(["FinanceOperator", "Payee"])).canRead)
    }
    @Test func listPaginationAndParticipantRetryIdentity() async throws {
        let api = ConfigurationStub(), repo = ConfigurationRepository(apiService: ConfigurationStub())
        let repository = ConfigurationRepository(apiService: api)
        let catalog = try await repository.load()
        #expect(catalog.accounts.count == 100 && api.accountOffsets == [0, 100] && api.participantOffsets == [0])
        let vm = ParticipantCreationViewModel(canManage: true, repository: repository)
        vm.name = "Synthetic test participant"; api.failRegistration = true
        await vm.create(); #expect(vm.error != nil && vm.result == nil)
        vm.name = "A changed name"; api.failRegistration = false
        await vm.create()
        #expect(api.requests.count == 2 && api.requests[0].id == api.requests[1].id && api.requests[0].name == api.requests[1].name)
        #expect(vm.result?.name == "Synthetic test participant")
        let denied = ParticipantCreationViewModel(canManage: false, repository: repo)
        denied.name = "Synthetic"; await denied.create(); #expect(denied.result == nil)
    }
    @Test func backendErrorsExplainFixtureAndMappingFailures() {
        let problem = APIProblem(code: "FIXTURE_FAILED", message: "The request is invalid.", title: nil, correlationId: nil, errors: nil)
        #expect(configurationErrorMessage(APIError.rejected(status: 400, problem: problem, retryAfter: nil)) == L10n.adminFixtureFailed)
    }
}
