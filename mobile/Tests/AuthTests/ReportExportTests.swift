import Foundation
import Testing
@testable import AuthTestSupport

@MainActor private final class ReportExportAPIStub: ReportExportAPIProviding {
    var keys: [String] = []
    var filters: [ReportFilter] = []
    var failCreate = false, failDownload = false
    var downloads = 0
    func createReportExport(kind: FinancialExportKind, filter: ReportFilter, key: String) async throws -> FinancialReportExport {
        keys.append(key); filters.append(filter)
        if failCreate { throw APIError.transport }
        return FinancialReportExport(id: ClearingFixture.id, kind: kind.rawValue, generatedAtUtc: Date(), sha256: ClearingFixture.hash(ClearingFixture.payout), recordCount: 1, totals: [], downloadUrl: "https://untrusted.example/download")
    }
    func downloadReportExport(id: UUID) async throws -> APIDataResponse {
        downloads += 1
        if failDownload { throw APIError.transport }
        return ClearingFixture.csv(ClearingFixture.payout)
    }
}
@MainActor struct ReportExportTests {
    @Test func persistedCommandKeySurvivesRetryRepositoryRecreationAndNewSnapshot() async throws {
        let suite = "ReportExportTests." + UUID().uuidString
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let api = ReportExportAPIStub(); api.failCreate = true
        let user = SettlementDetailFixture.user(["FinanceOperator"])
        let filter = try ReportExportForm().filter(user: user)
        let repo = ReportExportRepository(apiService: api, defaults: defaults, serverScope: "https://test.example")
        await #expect(throws: APIError.self) { try await repo.create(kind: .accountBalances, filter: filter, userID: user.id) }
        let reopened = ReportExportRepository(apiService: api, defaults: defaults, serverScope: "https://test.example")
        api.failCreate = false
        _ = try await reopened.create(kind: .accountBalances, filter: filter, userID: user.id)
        #expect(api.keys.count == 2 && api.keys[0] == api.keys[1])
        try reopened.beginNew(kind: .accountBalances, filter: filter, userID: user.id)
        _ = try await reopened.create(kind: .accountBalances, filter: filter, userID: user.id)
        #expect(api.keys[2] != api.keys[1])
        _ = try await reopened.create(kind: .accountBalances, filter: filter, userID: "another-user")
        #expect(api.keys[3] != api.keys[2])
        let anotherServer = ReportExportRepository(apiService: api, defaults: defaults, serverScope: "https://other.example")
        _ = try await anotherServer.create(kind: .accountBalances, filter: filter, userID: user.id)
        #expect(api.keys[4] != api.keys[2])
    }
    @Test func downloadRetryDoesNotCreateAnotherReport() async throws {
        let suite = "ReportExportTests." + UUID().uuidString, api = ReportExportAPIStub()
        let defaults = try #require(UserDefaults(suiteName: suite)); defer { defaults.removePersistentDomain(forName: suite) }
        let repo = ReportExportRepository(apiService: api, defaults: defaults, serverScope: "test")
        let vm = ReportExportViewModel(user: SettlementDetailFixture.user(["FinanceOperator"]), repository: repo)
        api.failDownload = true
        await vm.export()
        #expect(vm.metadata != nil && vm.artifact == nil && vm.error != nil)
        api.failDownload = false
        await vm.export()
        #expect(api.keys.count == 1 && api.downloads == 2 && vm.artifact?.data == ClearingFixture.payout)
        vm.beginNew(); await vm.export()
        #expect(api.keys.count == 2 && api.keys[0] != api.keys[1])
    }
    @Test func reportFiltersPreservePayeeScopeAndRejectInvalidDates() throws {
        let payee = SettlementDetailFixture.user(["Payee"]), finance = SettlementDetailFixture.user(["FinanceOperator"])
        var form = ReportExportForm()
        form.partyID = UUID().uuidString
        #expect(try form.filter(user: payee).partyId == payee.partyId)
        form.kind = .trialBalance
        #expect(throws: APIError.self) { try form.filter(user: payee) }
        #expect(try form.filter(user: finance).partyId == nil)
        form.from = "2026-02-30"
        #expect(throws: (any Error).self) { try form.filter(user: finance) }
        form.from = "2026-12-12"; form.to = "2026-12-11"
        #expect(throws: (any Error).self) { try form.filter(user: finance) }
        form = ReportExportForm(); form.kind = .payeeStatement
        #expect(throws: (any Error).self) { try form.filter(user: finance) }
        #expect(FinancialExportKind.allowed(for: SettlementDetailFixture.user(["Auditor"])).count == 6)
        #expect(FinancialExportKind.allowed(for: SettlementDetailFixture.user(["Scheduler"])).isEmpty)
    }
}
