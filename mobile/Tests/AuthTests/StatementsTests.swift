import Foundation
import Testing
@testable import AuthTestSupport

@MainActor struct StatementsTests {
    private func setup(_ scenario: MockScenario = .populated) async throws -> (MockAPIService, AuthSession) {
        let api = MockAPIService(scenario: scenario, latency: .zero)
        let session = try await AuthRepository(apiService: api, credentialStore: MockCredentialStore()).signIn(username: "payee", password: "demo")
        return (api, session)
    }
    @Test func paginationPreservesCompositeIDsAndFullTotals() async throws {
        let (api, session) = try await setup()
        let party = try #require(session.user.partyId)
        let model = StatementsViewModel(partyId: party, repository: StatementsRepository(apiService: api))
        await model.reload()
        #expect(model.records.count == 20 && model.hasMore)
        let totals = model.totals
        await model.loadMore()
        #expect(model.records.count == 24 && !model.hasMore)
        #expect(Set(model.records.map(\.id)).count == 24)
        #expect(model.records.contains { $0.id.contains(":") })
        #expect(model.records.contains { $0.event == "Reservation" && $0.journalEntryId == nil && $0.accountId == nil })
        #expect(model.records.allSatisfy { $0.partyId == party })
        #expect(model.totals == totals)
        #expect(totals["grossAllocation"]?.amount == "61.50")
        model.currency = .kwd
        #expect(!model.isCurrent)
        await model.reload()
        #expect(model.totals["grossAllocation"]?.amount == "6.150")
    }
    @Test func ownPartyScopeIsEnforced() async throws {
        let (api, _) = try await setup()
        do {
            _ = try await api.statement(partyId: UUID(), currency: .usd, offset: 0, limit: 20)
            Issue.record("Another beneficiary's statement was exposed")
        } catch let APIError.rejected(status, _, _) { #expect(status == 404) }
    }
    @Test func missingPartyAndEmptyStatementsAreDistinct() async throws {
        let (api, session) = try await setup(.empty)
        let repo = StatementsRepository(apiService: api)
        let missing = StatementsViewModel(partyId: nil, repository: repo)
        await missing.reload()
        #expect(missing.errorMessage?.contains("beneficiary") == true)
        let empty = StatementsViewModel(partyId: session.user.partyId, repository: repo)
        await empty.reload()
        #expect(empty.errorMessage == nil && empty.records.isEmpty && !empty.hasMore)
        #expect(empty.totals.count == 6)
        #expect(empty.totals.values.allSatisfy { $0 == .zero(.usd) })
    }
    @Test func failedInitialRequestCanRetry() async throws {
        let (api, session) = try await setup(.statementsErrorOnce)
        let model = StatementsViewModel(partyId: session.user.partyId, repository: StatementsRepository(apiService: api))
        await model.reload()
        #expect(model.errorMessage != nil)
        await model.reload()
        #expect(model.errorMessage == nil && model.records.count == 20)
    }
    @Test func releasesAppearAsTwoJournalLinesWithSignedEscrowMovement() async throws {
        let (api, session) = try await setup()
        let party = try #require(session.user.partyId)
        _ = try await AuthRepository(apiService: api, credentialStore: MockCredentialStore()).signIn(username: "finance", password: "demo")
        let holds = try await api.escrowHolds(currency: .usd, offset: 0, limit: 100)
        let hold = try #require(holds.first { $0.partyId == party && $0.isDue(at: Date()) })
        let receipt = try await api.releaseEscrow(id: hold.id)
        _ = try await AuthRepository(apiService: api, credentialStore: MockCredentialStore()).signIn(username: "payee", password: "demo")
        let page = try await StatementsRepository(apiService: api).load(partyId: party, currency: .usd, offset: 0, limit: 100)
        #expect(page.records.filter { $0.journalEntryId == receipt.journalEntryId }.count == 2)
        #expect(page.totals["releasedEscrow"] == hold.held)
        #expect(page.totals["heldEscrow"]?.amount == "-10.25")
    }
}
