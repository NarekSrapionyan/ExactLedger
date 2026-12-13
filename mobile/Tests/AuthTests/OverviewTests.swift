import Foundation
import Testing
@testable import AuthTestSupport

@MainActor
private final class OverviewAPIStub: ReportsAPIProviding, SettlementsAPIProviding {
    var pages: [ReportResponse] = []
    var payout: ReportResponse = OverviewTests.page(kind: .payoutInstructions, rows: [], count: 0)
    var calls: [(ReportKind, Int)] = []
    var settlementCalls = 0
    var failure: Error?
    func report(_ kind: ReportKind, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportResponse {
        calls.append((kind, offset))
        if let failure { throw failure }
        if kind == .payoutInstructions { return payout }
        return pages.first(where: { $0.offset == offset }) ?? OverviewTests.page(rows: [], count: 0)
    }
    func settlements(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> SettlementPage {
        settlementCalls += 1
        return SettlementPage(items: [], offset: offset, limit: limit, hasMore: false)
    }
}

@MainActor
private final class DeferredOverviewRepository: OverviewRepositoryProviding {
    var pending: [LedgerCurrency: CheckedContinuation<OverviewSnapshot, any Error>] = [:]
    func load(currency: LedgerCurrency, access: OverviewAccess) async throws -> OverviewSnapshot {
        try await withCheckedThrowingContinuation { pending[currency] = $0 }
    }
    func waitFor(_ currency: LedgerCurrency) async throws {
        for _ in 0..<1000 {
            if pending[currency] != nil { return }
            await Task.yield()
        }
        throw APIError.transport
    }
    func finish(_ currency: LedgerCurrency) throws {
        let value = pending.removeValue(forKey: currency)
        let continuation = try #require(value)
        continuation.resume(returning: OverviewSnapshot(currency: currency, summary: nil, settlements: [], hasMoreSettlements: false, loadedAt: Date()))
    }
}

@MainActor
struct OverviewTests {
    static func access(_ roles: [String] = ["FinanceOperator"]) -> OverviewAccess {
        OverviewAccess(user: user(roles))
    }
    static func user(_ roles: [String] = ["FinanceOperator"]) -> AuthenticatedUser {
        AuthenticatedUser(id: "test", username: "test", roles: roles, clientId: nil, partyId: nil)
    }
    static func page(kind: ReportKind = .accountBalances, rows: [[String: String]], count: Int,
                     offset: Int = 0, totals: [ReportCurrencyTotal] = []) -> ReportResponse {
        ReportResponse(kind: kind.rawValue, filter: ReportFilter(currency: "USD", partyId: nil, from: nil, to: nil, cutSequence: nil, batchId: nil),
                       columns: [], rows: rows, recordCount: count, offset: offset, limit: 1000, totals: totals)
    }
    static func row(type: String = "Payable", balance: String, reserved: String = "0.00", available: String) -> [String: String] {
        ["accountId": UUID().uuidString, "accountType": type, "currency": "USD", "balance": balance, "reserved": reserved, "available": available]
    }

    @Test func repositoryLoadsEveryAccountPageAndUsesFullPayoutTotals() async throws {
        let api = OverviewAPIStub()
        api.pages = [Self.page(rows: [Self.row(balance: "100.50", reserved: "10.00", available: "90.50"),
                                     Self.row(type: "Revenue", balance: "9999.00", available: "0.00")], count: 4),
                     Self.page(rows: [Self.row(balance: "200.25", reserved: "20.00", available: "180.25"),
                                      Self.row(type: "Escrow", balance: "5.00", available: "0.00")], count: 4, offset: 2)]
        api.payout = Self.page(kind: .payoutInstructions, rows: [["paid": "1.00"]], count: 500,
                               totals: [ReportCurrencyTotal(currency: .usd, amounts: ["paid": "3456.78"])])
        let result = try await OverviewRepository(apiService: api).load(currency: .usd, access: Self.access())
        #expect(result.summary?.available.amount == "270.75")
        #expect(result.summary?.payable.amount == "300.75")
        #expect(result.summary?.reserved.amount == "30.00")
        #expect(result.summary?.escrow.amount == "5.00")
        #expect(result.summary?.confirmedPayouts.amount == "3456.78")
        #expect(api.calls.filter { $0.0 == .accountBalances }.map { $0.1 } == [0, 2])
    }

    @Test func partialDuplicateOrChangingPagesFailInsteadOfShowingPartialTotals() async {
        let first = Self.row(balance: "1.00", available: "1.00")
        let variants = [
            [Self.page(rows: [first], count: 2), Self.page(rows: [], count: 2, offset: 1)],
            [Self.page(rows: [first], count: 2), Self.page(rows: [first], count: 2, offset: 1)],
            [Self.page(rows: [first], count: 2), Self.page(rows: [], count: 1, offset: 1)]
        ]
        for pages in variants {
            let api = OverviewAPIStub()
            api.pages = pages
            do {
                _ = try await OverviewRepository(apiService: api).load(currency: .usd, access: Self.access())
                Issue.record("Expected incomplete report to fail")
            } catch { #expect(error is APIError) }
        }
    }

    @Test func missingTotalsOnNonemptyReportDoNotBecomeZero() async {
        let api = OverviewAPIStub()
        api.payout = Self.page(kind: .payoutInstructions, rows: [], count: 10)
        do {
            _ = try await OverviewRepository(apiService: api).load(currency: .usd, access: Self.access())
            Issue.record("Expected missing paid total to fail")
        } catch { #expect(error is APIError) }
    }

    @Test func emptyReportsAreValidZeroBalances() async throws {
        let result = try await OverviewRepository(apiService: OverviewAPIStub()).load(currency: .usd, access: Self.access())
        #expect(result.summary?.available.amount == "0.00")
        #expect(result.summary?.confirmedPayouts.amount == "0.00")
    }

    @Test func rolesGateRequestsWithoutAdministratorBypass() async throws {
        let api = OverviewAPIStub()
        let result = try await OverviewRepository(apiService: api).load(currency: .usd, access: Self.access(["ConfigurationAdministrator"]))
        #expect(result.summary == nil)
        #expect(api.calls.isEmpty)
        #expect(api.settlementCalls == 1)
        #expect(Self.access(["Payee", "ConfigurationAdministrator"]).ownBalancesOnly)
        #expect(!Self.access(["Payee", "ConfigurationAdministrator"]).ownSettlementsOnly)
        #expect(!Self.access(["Payee", "FinanceOperator"]).ownBalancesOnly)
        #expect(!Self.access(["Integrator"]).canReadBalances)
    }

    @Test func exactAdditionHandlesSignedValuesBeyondDecimalRange() throws {
        func money(_ amount: String) throws -> MoneyAmount { try MoneyAmount(amount: amount, currency: .usd) }
        #expect(try money("999999999999999999999999999999999999999999999999.99").adding(money("0.01")).amount == "1000000000000000000000000000000000000000000000000.00")
        #expect(try money("1000.00").adding(money("-0.01")).amount == "999.99")
        #expect(try money("-10.00").adding(money("10.00")).amount == "0.00")
        for a in -25...25 {
            for b in -25...25 {
                #expect(try money("\(a).00").adding(money("\(b).00")).amount == "\(a + b).00")
            }
        }
        #expect(try MoneyAmount(amount: "42800", currency: .jpy).formatted == "JPY 42,800")
        #expect(try MoneyAmount(amount: "124.500", currency: .kwd).formatted == "KWD 124.500")
        #expect(throws: APIError.self) { try money("1.00").adding(MoneyAmount(amount: "1", currency: .jpy)) }
    }

    @Test func malformedAmountsAreRejected() throws {
        for value in ["1.234", "01.00", "-0.00", "1e3", "NaN", "1.00\n"] {
            #expect(throws: APIError.self) { try MoneyAmount(amount: value, currency: .usd) }
        }
        #expect(throws: (any Error).self) { try APIService.decoder().decode(MoneyAmount.self, from: Data(#"{"amount":1,"currency":"USD"}"#.utf8)) }
    }

    @Test func currencySwitchIgnoresLateResponse() async throws {
        let repo = DeferredOverviewRepository()
        let model = OverviewViewModel(user: Self.user(), repository: repo)
        let first = Task { await model.load() }
        try await repo.waitFor(.usd)
        model.currency = .jpy
        let second = Task { await model.load() }
        try await repo.waitFor(.jpy)
        #expect(model.snapshot == nil)
        try repo.finish(.jpy)
        await second.value
        try repo.finish(.usd)
        await first.value
        #expect(model.snapshot?.currency == .jpy)
    }

    @Test func failedRefreshClearsStaleAmountsAndRetryRecovers() async {
        let api = OverviewAPIStub()
        let model = OverviewViewModel(user: Self.user(), repository: OverviewRepository(apiService: api))
        await model.load()
        #expect(model.snapshot != nil)
        api.failure = APIError.transport
        await model.load()
        #expect(model.snapshot == nil)
        #expect(model.errorMessage != nil)
        api.failure = nil
        await model.load()
        #expect(model.errorMessage == nil)
        #expect(model.snapshot != nil)
    }

    @Test func payeeSettlementDecodesWithoutFullAccessFields() throws {
        let json = #"{"items":[{"id":"10000000-0000-0000-0000-000000000001","postedAtUtc":"2026-11-30T00:00:00Z","currency":"USD","allocations":[{"component":"Payable","amount":{"amount":"184.45","currency":"USD"}}]}],"offset":0,"limit":5,"hasMore":false}"#
        let page = try APIService.decoder().decode(SettlementPage.self, from: Data(json.utf8))
        #expect(page.items[0].gross == nil)
        #expect(page.items[0].allocations?[0].amount.amount == "184.45")
    }
}
