import Foundation
import Testing
@testable import AuthTestSupport

@MainActor
struct EscrowTests {
    private func session(_ api: MockAPIService, username: String = "finance") async throws -> AuthSession {
        try await AuthRepository(apiService: api, credentialStore: MockCredentialStore()).signIn(username: username, password: "demo")
    }

    @Test func paginationAndStatusFiltersPreserveAllHolds() async throws {
        let api = MockAPIService(latency: .zero)
        let user = try await session(api).user
        let model = EscrowViewModel(user: user, repository: EscrowRepository(apiService: api))
        await model.reload()
        #expect(model.items.count == 20)
        #expect(model.hasMore)
        await model.loadMore()
        #expect(model.items.count == 24)
        #expect(!model.hasMore)
        model.status = .due
        #expect(model.visibleItems.count == 6)
        model.status = .held
        #expect(model.visibleItems.count == 12)
        model.status = .released
        #expect(model.visibleItems.count == 6)
        model.currency = .kwd
        await model.reload()
        #expect(model.items.count == 8)
        #expect(model.items.allSatisfy { $0.held.currency == .kwd })
        #expect(model.visibleItems.count == 2)
    }

    @Test func releasesArePersistentIdempotentAndReconcileWithOverview() async throws {
        for currency in LedgerCurrency.allCases {
            let api = MockAPIService(latency: .zero)
            let user = try await session(api).user
            let repo = EscrowRepository(apiService: api)
            let overview = OverviewRepository(apiService: api)
            let before = try #require(try await overview.load(currency: currency, access: OverviewAccess(user: user)).summary)
            let holds = try await repo.load(currency: currency, offset: 0, limit: 100)
            let heldTotal = try holds.filter { $0.state == .held }.reduce(MoneyAmount.zero(currency)) { try $0.adding($1.held) }
            #expect(heldTotal == before.escrow)
            let hold = try #require(holds.first { $0.isDue(at: Date()) })
            let receipt = try await repo.release(hold)
            #expect(try await repo.release(hold) == receipt)
            let refreshed = try await repo.load(currency: currency, offset: 0, limit: 100)
            #expect(refreshed.first { $0.id == hold.id }?.state == .released)
            let after = try #require(try await overview.load(currency: currency, access: OverviewAccess(user: user)).summary)
            #expect(after.available == (try before.available.adding(hold.held)))
            #expect(after.payable == (try before.payable.adding(hold.held)))
            #expect(try after.escrow.adding(hold.held) == before.escrow)
            #expect(after.reserved == before.reserved)
            #expect(after.confirmedPayouts == before.confirmedPayouts)
        }
    }

    @Test func readOnlyRolesCannotReleaseAndPayeeIsScoped() async throws {
        for name in ["payee", "auditor"] {
            let api = MockAPIService(latency: .zero)
            let user = try await session(api, username: name).user
            let repo = EscrowRepository(apiService: api)
            let model = EscrowViewModel(user: user, repository: repo)
            await model.reload()
            #expect(!model.canRelease)
            if name == "payee" {
                #expect(model.items.count == 12)
                #expect(model.items.allSatisfy { $0.partyId == user.partyId })
            }
            let hold = try #require(model.items.first { $0.isDue(at: Date()) })
            model.prepareRelease(hold)
            #expect(model.pendingRelease == nil)
            do {
                _ = try await repo.release(hold)
                Issue.record("Read-only user released escrow")
            } catch let APIError.rejected(status, _, _) { #expect(status == 403) }
        }
    }

    @Test func futureAndRefundedHoldsCannotRelease() async throws {
        let api = MockAPIService(latency: .zero)
        _ = try await session(api)
        let repo = EscrowRepository(apiService: api)
        let holds = try await repo.load(currency: .usd, offset: 0, limit: 100)
        for hold in holds where hold.state == .refunded || (hold.state == .held && !hold.isDue(at: Date())) {
            do {
                _ = try await repo.release(hold)
                Issue.record("Ineligible hold released")
            } catch let APIError.rejected(status, _, _) { #expect(status == 409) }
        }
    }

    @Test func failedReleaseLeavesHoldUnchangedAndRetrySucceeds() async throws {
        let api = MockAPIService(scenario: .escrowReleaseErrorOnce, latency: .zero)
        let user = try await session(api).user
        let model = EscrowViewModel(user: user, repository: EscrowRepository(apiService: api))
        await model.reload()
        let hold = try #require(model.items.first { $0.isDue(at: Date()) })
        model.prepareRelease(hold)
        await model.confirmRelease()
        #expect(model.releaseError != nil)
        #expect(model.receipt == nil)
        #expect(model.items.first { $0.id == hold.id } == hold)
        await model.confirmRelease()
        #expect(model.releaseError == nil)
        let receipt = try #require(model.receipt)
        #expect(model.items.first { $0.id == hold.id }?.state == .released)
        await model.confirmRelease()
        #expect(model.receipt == receipt)
        #expect(api.escrowReceipts.count == 1)
    }

    @Test func emptyAndErrorStatesRecover() async throws {
        for scenario in [MockScenario.empty, .escrowErrorOnce] {
            let api = MockAPIService(scenario: scenario, latency: .zero)
            let user = try await session(api).user
            let model = EscrowViewModel(user: user, repository: EscrowRepository(apiService: api))
            await model.reload()
            if scenario == .empty {
                #expect(model.items.isEmpty && !model.hasMore && model.errorMessage == nil)
            } else {
                #expect(model.errorMessage != nil)
                await model.reload()
                #expect(model.errorMessage == nil && !model.items.isEmpty)
            }
        }
    }
}

@MainActor
private final class ControlledEscrowRepository: EscrowRepositoryProviding {
    var read: CheckedContinuation<[EscrowHold], any Error>?
    var write: CheckedContinuation<EscrowRelease, any Error>?
    var writes = 0
    func load(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> [EscrowHold] {
        try await withCheckedThrowingContinuation { read = $0 }
    }
    func release(_ hold: EscrowHold) async throws -> EscrowRelease {
        writes += 1
        return try await withCheckedThrowingContinuation { write = $0 }
    }
    func waitForRead() async throws {
        for _ in 0..<1000 { if read != nil { return }; await Task.yield() }
        throw APIError.transport
    }
    func waitForWrite() async throws {
        for _ in 0..<1000 { if write != nil { return }; await Task.yield() }
        throw APIError.transport
    }
}

extension EscrowTests {
    @Test func inFlightReleaseBlocksDuplicatesAndStaleReadsCannotUndoSuccess() async throws {
        let api = MockAPIService(latency: .zero)
        let user = try await session(api).user
        let holds = try await api.escrowHolds(currency: nil, offset: 0, limit: 20)
        let hold = try #require(holds.first { $0.isDue(at: Date()) })
        let repo = ControlledEscrowRepository()
        let model = EscrowViewModel(user: user, repository: repo)
        let initial = Task { await model.reload() }
        try await repo.waitForRead()
        repo.read?.resume(returning: holds); repo.read = nil
        await initial.value
        let page = Task { await model.loadMore() }
        try await repo.waitForRead()
        model.prepareRelease(hold)
        let release = Task { await model.confirmRelease() }
        try await repo.waitForWrite()
        #expect(model.isReleasing)
        #expect(model.items.first { $0.id == hold.id }?.state == .held)
        await model.confirmRelease()
        #expect(repo.writes == 1)
        let receipt = EscrowRelease(holdId: hold.id, settlementId: hold.settlementId, partyId: hold.partyId,
                                    journalEntryId: UUID(), amount: hold.held, releasedAtUtc: Date())
        repo.write?.resume(returning: receipt); repo.write = nil
        await release.value
        repo.read?.resume(returning: [hold]); repo.read = nil
        await page.value
        #expect(!model.isReleasing && !model.isLoadingMore)
        #expect(model.items.count == 20)
        #expect(model.items.first { $0.id == hold.id }?.state == .released)
        #expect(model.pageErrorMessage == nil)
    }
}
