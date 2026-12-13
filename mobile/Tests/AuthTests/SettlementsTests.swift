import Foundation
import Testing
@testable import AuthTestSupport

@MainActor
private final class SettlementAPIStub: SettlementsAPIProviding {
    var response: SettlementPage
    init(_ response: SettlementPage) { self.response = response }
    func settlements(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> SettlementPage { response }
}

@MainActor
private final class DelayedSettlementRepository: SettlementsRepositoryProviding {
    var pending: [String: CheckedContinuation<SettlementPage, any Error>] = [:]
    func load(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> SettlementPage {
        try await withCheckedThrowingContinuation { pending[key(currency, offset)] = $0 }
    }
    func waitFor(_ currency: LedgerCurrency?, _ offset: Int) async throws {
        for _ in 0..<1000 {
            if pending[key(currency, offset)] != nil { return }
            await Task.yield()
        }
        throw APIError.transport
    }
    func complete(_ currency: LedgerCurrency?, _ offset: Int, items: [SettlementListItem], hasMore: Bool) throws {
        let value = pending.removeValue(forKey: key(currency, offset))
        let continuation = try #require(value)
        continuation.resume(returning: SettlementPage(items: items, offset: offset, limit: 20, hasMore: hasMore))
    }
    private func key(_ currency: LedgerCurrency?, _ offset: Int) -> String { "\(currency?.rawValue ?? "all")-\(offset)" }
}

@MainActor
struct SettlementsTests {
    private func mock(_ scenario: MockScenario = .populated, user: String = "finance") async throws -> MockAPIService {
        let api = MockAPIService(scenario: scenario, latency: .zero)
        let token = try await api.login(LoginRequest(username: user, password: "demo"))
        api.credential = StoredCredential(accessToken: token.accessToken, expiresAt: token.expiresAtUtc)
        return api
    }

    static func item(_ currency: LedgerCurrency = .usd, id: UUID = UUID()) -> SettlementListItem {
        SettlementListItem(id: id, postedAtUtc: Date(), currency: currency, gross: .zero(currency),
                           clientId: "client", tradeId: "reference", allocations: nil)
    }

    @Test func mockPaginationLoadsAllFortyTwoWithoutDuplicates() async throws {
        let api = try await mock()
        let model = SettlementsViewModel(repository: SettlementsRepository(apiService: api))
        await model.loadIfNeeded()
        #expect(model.items.count == 20)
        #expect(Set(model.items.map(\.currency)) == Set(LedgerCurrency.allCases))
        await model.loadMore()
        #expect(model.items.count == 40)
        await model.loadMore()
        #expect(model.items.count == 42)
        #expect(Set(model.items.map(\.id)).count == 42)
        #expect(!model.hasMore)
        await model.loadIfNeeded()
        #expect(model.items.count == 42)
    }

    @Test func filtersResetPagesAndSearchNeverChangesServerOffset() async throws {
        let api = try await mock()
        let model = SettlementsViewModel(repository: SettlementsRepository(apiService: api))
        await model.reload()
        model.searchText = "DEMO-USD-88412"
        #expect(model.visibleItems.count == 1)
        await model.loadMore()
        #expect(model.items.count == 40)
        #expect(model.visibleItems.count == 1)
        model.filter = .kwd
        #expect(model.visibleItems.isEmpty)
        model.searchText = ""
        await model.loadIfNeeded()
        #expect(model.items.count == 14)
        #expect(model.items.allSatisfy { $0.currency == .kwd })
        #expect(!model.hasMore)
    }

    @Test func pageFailurePreservesRowsAndRetriesSameOffset() async throws {
        let api = try await mock(.settlementsPageErrorOnce)
        let model = SettlementsViewModel(repository: SettlementsRepository(apiService: api))
        await model.reload()
        let ids = model.items.map(\.id)
        await model.loadMore()
        #expect(model.pageErrorMessage != nil)
        #expect(model.items.map(\.id) == ids)
        await model.loadMore()
        #expect(model.pageErrorMessage == nil)
        #expect(model.items.count == 40)
        #expect(Array(model.items.prefix(20)).map(\.id) == ids)
    }

    @Test func emptyAndInitialFailureHaveDistinctStates() async throws {
        let emptyAPI = try await mock(.empty)
        let empty = SettlementsViewModel(repository: SettlementsRepository(apiService: emptyAPI))
        await empty.reload()
        #expect(empty.items.isEmpty)
        #expect(empty.errorMessage == nil)
        #expect(empty.loadedFilter == .all)
        let failingAPI = try await mock(.settlementsErrorOnce)
        let failing = SettlementsViewModel(repository: SettlementsRepository(apiService: failingAPI))
        await failing.reload()
        #expect(failing.errorMessage != nil)
        #expect(failing.loadedFilter == nil)
        await failing.reload()
        #expect(failing.errorMessage == nil)
        #expect(failing.items.count == 20)
    }

    @Test func payeeListPreservesRestrictedPayload() async throws {
        let api = try await mock(user: "payee")
        let page = try await SettlementsRepository(apiService: api).load(currency: nil, offset: 0, limit: 20)
        #expect(page.items.allSatisfy { $0.gross == nil && $0.clientId == nil && $0.tradeId == nil && $0.allocations != nil })
    }

    @Test func repositoryRejectsInvalidOrMixedPages() async {
        let item = Self.item()
        let pages = [
            SettlementPage(items: [item], offset: 1, limit: 20, hasMore: false),
            SettlementPage(items: [item, item], offset: 0, limit: 20, hasMore: false),
            SettlementPage(items: [], offset: 0, limit: 20, hasMore: true),
            SettlementPage(items: [Self.item(.kwd)], offset: 0, limit: 20, hasMore: false)
        ]
        for page in pages {
            do {
                _ = try await SettlementsRepository(apiService: SettlementAPIStub(page)).load(currency: .usd, offset: 0, limit: 20)
                Issue.record("Expected invalid pagination or currency")
            } catch { #expect(error is APIError) }
        }
    }

    @Test func latePaginationCannotPolluteNewFilter() async throws {
        let repo = DelayedSettlementRepository()
        let model = SettlementsViewModel(repository: repo)
        let initial = Task { await model.reload() }
        try await repo.waitFor(nil, 0)
        try repo.complete(nil, 0, items: [Self.item()], hasMore: true)
        await initial.value
        let more = Task { await model.loadMore() }
        try await repo.waitFor(nil, 1)
        model.filter = .jpy
        let replacement = Task { await model.loadIfNeeded() }
        try await repo.waitFor(.jpy, 0)
        try repo.complete(.jpy, 0, items: [Self.item(.jpy)], hasMore: false)
        await replacement.value
        try repo.complete(nil, 1, items: [Self.item()], hasMore: false)
        await more.value
        #expect(model.items.count == 1)
        #expect(model.items[0].currency == .jpy)
        #expect(!model.isLoadingMore)
    }

    @Test func navigationMatchesRolesAndDoesNotGrantAdminFinanceTabs() {
        func tabs(_ roles: [String]) -> [MainTab] {
            MainNavigationViewModel(user: AuthenticatedUser(id: "test", username: "test", roles: roles, clientId: nil, partyId: nil)).tabs
        }
        #expect(tabs(["FinanceOperator"]) == [.overview, .settlements, .escrow, .reports, .more])
        #expect(tabs(["Payee"]) == [.overview, .settlements, .escrow, .statements])
        #expect(tabs(["ConfigurationAdministrator"]) == [.overview, .settlements, .more])
        #expect(tabs(["Integrator"]) == [.overview, .settlements, .more])
        #expect(tabs(["ConfigurationAdministrator", "Payee"]) == [.overview, .settlements, .escrow, .statements, .more])
        #expect(tabs(["Payee", "FinanceOperator"]) == [.overview, .settlements, .escrow, .reports, .more])
    }
}
