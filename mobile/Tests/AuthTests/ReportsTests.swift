import Foundation
import Testing
@testable import AuthTestSupport

@MainActor
private final class ReportPageStub: ReportsRepositoryProviding {
    var pages: [ReportPage] = []
    var offsets: [Int] = []
    var fails = false
    func load(kind: ReportKind, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportPage {
        offsets.append(offset)
        if fails { throw APIError.transport }
        return pages.removeFirst()
    }
}

@MainActor
struct ReportsTests {
    private func api(_ scenario: MockScenario = .populated) async throws -> MockAPIService {
        let api = MockAPIService(scenario: scenario, latency: .zero)
        _ = try await AuthRepository(apiService: api, credentialStore: MockCredentialStore()).signIn(username: "finance", password: "demo")
        return api
    }

    @Test func fullTotalsStayTheSameAcrossPagesAndCurrencies() async throws {
        let repo = ReportsRepository(apiService: try await api())
        for kind in ReportKind.allCases {
            for currency in LedgerCurrency.allCases {
                let first = try await repo.load(kind: kind, currency: currency, offset: 0, limit: 1)
                let second = try await repo.load(kind: kind, currency: currency, offset: 1, limit: 1)
                #expect(first.recordCount == 2)
                #expect(first.records.count == 1 && second.records.count == 1)
                #expect(first.records.first?.id != second.records.first?.id)
                #expect(first.totals == second.totals)
                #expect(first.totals.values.allSatisfy { $0.currency == currency })
                #expect(first.columns.contains(kind.identityColumn))
            }
        }
    }

    @Test func emptyReportsUseExactZeroTotals() async throws {
        let repo = ReportsRepository(apiService: try await api(.empty))
        for kind in ReportKind.allCases {
            let page = try await repo.load(kind: kind, currency: .kwd, offset: 0, limit: 20)
            #expect(page.records.isEmpty && page.recordCount == 0)
            #expect(page.totals.count == 3)
            #expect(page.totals.values.allSatisfy { $0.amount == "0.000" })
        }
    }

    @Test func initialErrorRecoversAndSelectionReloads() async throws {
        let model = ReportsViewModel(repository: ReportsRepository(apiService: try await api(.reportsErrorOnce)))
        await model.reload()
        #expect(model.errorMessage != nil && model.records.isEmpty)
        await model.reload()
        #expect(model.errorMessage == nil && model.records.count == 2)
        model.kind = .payoutInstructions
        model.currency = .jpy
        #expect(!model.isCurrent)
        await model.reload()
        #expect(model.isCurrent && model.totals["paid"]?.amount == "1200000")
    }

    @Test func failedPageRetriesSameOffsetAndChangedTotalsRequireRefresh() async throws {
        let stub = ReportPageStub()
        let records = (0..<20).map { _ in ReportRecord(id: UUID(), values: [:]) }
        let totals = ["paid": MoneyAmount.zero(.usd)]
        stub.pages = [ReportPage(columns: [], records: records, recordCount: 21, totals: totals)]
        let model = ReportsViewModel(repository: stub)
        await model.reload()
        stub.fails = true
        await model.loadMore()
        #expect(model.records.count == 20 && model.pageErrorMessage != nil)
        stub.fails = false
        stub.pages = [ReportPage(columns: [], records: [ReportRecord(id: UUID(), values: [:])], recordCount: 21,
                                totals: ["paid": try MoneyAmount(amount: "1.00", currency: .usd)])]
        await model.loadMore()
        #expect(model.records.count == 20 && model.totals == totals)
        #expect(model.pageErrorMessage?.contains("changed") == true)
        stub.pages = [ReportPage(columns: [], records: [ReportRecord(id: UUID(), values: [:])], recordCount: 21, totals: totals)]
        await model.loadMore()
        #expect(model.records.count == 21 && !model.hasMore && model.pageErrorMessage == nil)
        #expect(stub.offsets == [0, 20, 20, 20])
    }

    @Test func duplicateRowsNeverAppend() async throws {
        let stub = ReportPageStub()
        let record = ReportRecord(id: UUID(), values: [:])
        stub.pages = [ReportPage(columns: [], records: [record], recordCount: 2, totals: [:]),
                      ReportPage(columns: [], records: [record], recordCount: 2, totals: [:])]
        let model = ReportsViewModel(repository: stub)
        await model.reload()
        await model.loadMore()
        #expect(model.records.count == 1 && model.pageErrorMessage != nil)
    }
}
