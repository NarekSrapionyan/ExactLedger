import Foundation
import Testing
@testable import AuthTestSupport

@MainActor
struct MockModeTests {
    @Test func defaultCompositionRunsWithoutAPIConfiguration() async throws {
        let container = try AppContainer()
        #expect(container.usesMockData)
        #expect(container.authViewModel.username == "finance")
        #expect(container.authViewModel.password == "demo")
        await container.authViewModel.restoreSession()
        #expect(container.authViewModel.state == .signedOut)
        await container.authViewModel.signIn()
        guard case let .signedIn(session) = container.authViewModel.state else {
            Issue.record("Default app should sign in with local demo credentials")
            return
        }
        let overview = try await container.overviewRepository.load(currency: .usd, access: OverviewAccess(user: session.user))
        #expect(overview.summary?.available.amount == "48290.45")
        #expect(overview.settlements.count == 5)
        #expect(overview.hasMoreSettlements)
        container.authViewModel.signOut()
        #expect(container.authViewModel.state == .signedOut)
    }

    @Test func financeDataUsesRealRepositoryMappingForEveryCurrency() async throws {
        let api = MockAPIService(latency: .zero)
        let auth = AuthRepository(apiService: api, credentialStore: MockCredentialStore())
        let session = try await auth.signIn(username: "finance", password: "demo")
        let overview = OverviewRepository(apiService: api)
        let expected = [LedgerCurrency.usd: "48290.45", .jpy: "428000", .kwd: "4829.045"]
        for currency in LedgerCurrency.allCases {
            let data = try await overview.load(currency: currency, access: OverviewAccess(user: session.user))
            let summary = try #require(data.summary)
            #expect(summary.available.amount == expected[currency])
            #expect(try summary.available.adding(summary.reserved) == summary.payable)
            #expect(data.settlements.allSatisfy { $0.gross?.currency == currency })
        }
    }

    @Test func payeeReceivesOnlyOwnAllocationsAndSmallerBalances() async throws {
        let api = MockAPIService(latency: .zero)
        let auth = AuthRepository(apiService: api, credentialStore: MockCredentialStore())
        let session = try await auth.signIn(username: "payee", password: "demo")
        let data = try await OverviewRepository(apiService: api).load(currency: .usd, access: OverviewAccess(user: session.user))
        #expect(data.summary?.available.amount == "1840.50")
        #expect(data.settlements.allSatisfy { $0.gross == nil && $0.clientId == nil && $0.tradeId == nil && $0.allocations != nil })
        let report = try await api.report(.accountBalances, currency: .usd, offset: 0, limit: 1000)
        #expect(report.filter.partyId == session.user.partyId)
    }

    @Test func administratorCannotRequestFinanceData() async throws {
        let api = MockAPIService(latency: .zero)
        let auth = AuthRepository(apiService: api, credentialStore: MockCredentialStore())
        let session = try await auth.signIn(username: "admin", password: "demo")
        let data = try await OverviewRepository(apiService: api).load(currency: .usd, access: OverviewAccess(user: session.user))
        #expect(data.summary == nil)
        #expect(!data.settlements.isEmpty)
        do {
            _ = try await api.report(.accountBalances, currency: .usd, offset: 0, limit: 1000)
            Issue.record("Admin mock must not imply finance permission")
        } catch let APIError.rejected(status, _, _) { #expect(status == 403) }
    }

    @Test func invalidLoginAndSignOutBehaveLikeLiveAuth() async throws {
        let api = MockAPIService(latency: .zero)
        let store = MockCredentialStore()
        let auth = AuthRepository(apiService: api, credentialStore: store)
        do {
            _ = try await auth.signIn(username: "finance", password: "wrong")
            Issue.record("Expected invalid credentials")
        } catch let APIError.rejected(status, problem, _) {
            #expect(status == 401)
            #expect(problem?.code == "INVALID_CREDENTIALS")
        }
        #expect(try store.load() == nil)
        let session = try await auth.signIn(username: "finance", password: "demo")
        #expect(try await auth.restoreSession()?.user == session.user)
        try auth.signOut()
        #expect(api.credential == nil)
        #expect(try await auth.restoreSession() == nil)
    }

    @Test func emptyScenarioReturnsZeroBalancesAndNoActivity() async throws {
        let api = MockAPIService(scenario: .empty, latency: .zero)
        let session = try await AuthRepository(apiService: api, credentialStore: MockCredentialStore()).signIn(username: "finance", password: "demo")
        let data = try await OverviewRepository(apiService: api).load(currency: .kwd, access: OverviewAccess(user: session.user))
        #expect(data.summary?.available.amount == "0.000")
        #expect(data.summary?.confirmedPayouts.amount == "0.000")
        #expect(data.settlements.isEmpty)
    }

    @Test func oneTimeErrorScenarioRecoversOnRetry() async throws {
        let api = MockAPIService(scenario: .overviewErrorOnce, latency: .zero)
        let auth = AuthRepository(apiService: api, credentialStore: MockCredentialStore())
        let session = try await auth.signIn(username: "finance", password: "demo")
        let model = OverviewViewModel(user: session.user, repository: OverviewRepository(apiService: api))
        await model.load()
        #expect(model.errorMessage != nil)
        await model.load()
        #expect(model.errorMessage == nil)
        #expect(model.snapshot?.summary != nil)
    }

    @Test func expiredMockTokenInvalidatesSession() async throws {
        var now = Date()
        let api = MockAPIService(latency: .zero, now: { now })
        let store = MockCredentialStore()
        let auth = AuthRepository(apiService: api, credentialStore: store, now: { now })
        var expired = false
        auth.onSessionExpired = { expired = true }
        _ = try await auth.signIn(username: "finance", password: "demo")
        now = now.addingTimeInterval(1801)
        do {
            _ = try await api.settlements(currency: .usd, offset: 0, limit: 5)
            Issue.record("Expected expiry")
        } catch let APIError.rejected(status, _, _) { #expect(status == 401) }
        #expect(expired)
        #expect(try store.load() == nil)
    }
}
