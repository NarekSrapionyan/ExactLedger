import Foundation
import Testing
@testable import AuthTestSupport

@MainActor private final class ClearingAPIStub: ClearingAPIProviding {
    var state: ClearingState = .prepared
    var noWork = false, failPrepare = false, loseConfirmationResponse = false, mismatch = false, existing = false
    var busyOnce = false, busyPrepareOnce = false, rejectAltered = false, forbidden = false
    var prepareRequests: [PrepareClearingRequest] = []
    var confirmationBodies: [Data] = []
    var exportCount = 0, simulateCount = 0
    var pauseConfirmation = false
    var confirmationGate: CheckedContinuation<Void, Never>?
    func clearingBatches(offset: Int) async throws -> [ClearingBatch] { [try ClearingFixture.batch(state)] }
    func clearingBatch(id: UUID) async throws -> ClearingBatch { try ClearingFixture.batch(state) }
    func prepareClearing(_ value: PrepareClearingRequest) async throws -> PreparedClearing? {
        prepareRequests.append(value)
        if failPrepare { throw APIError.transport }
        if busyPrepareOnce { busyPrepareOnce = false; throw ledgerBusy }
        return noWork ? nil : PreparedClearing(batch: try ClearingFixture.batch(state), created: !existing)
    }
    func exportClearing(id: UUID) async throws -> ClearingBatch { exportCount += 1; if state == .prepared { state = .exported }; return try ClearingFixture.batch(state) }
    func downloadPayout(id: UUID) async throws -> APIDataResponse { ClearingFixture.csv(ClearingFixture.payout) }
    func simulateStatement(id: UUID) async throws -> APIDataResponse { simulateCount += 1; return ClearingFixture.csv(ClearingFixture.statement) }
    func confirmClearing(id: UUID, statement: Data) async throws -> ClearingBatch {
        confirmationBodies.append(statement)
        if pauseConfirmation { await withCheckedContinuation { confirmationGate = $0 } }
        if busyOnce { busyOnce = false; throw ledgerBusy }
        if forbidden { throw APIError.rejected(status: 403, problem: nil, retryAfter: nil) }
        if rejectAltered && statement != ClearingFixture.statement { mismatch = true }
        defer { if rejectAltered { mismatch = false } }
        if mismatch { throw APIError.rejected(status: 409, problem: APIProblem(code: "STATEMENT_MISMATCH", message: nil, title: nil, correlationId: nil, details: [APIProblemDetail(code: "AmountMismatch", subject: nil, line: 2)], errors: nil), retryAfter: nil) }
        state = .confirmed
        if loseConfirmationResponse { loseConfirmationResponse = false; throw APIError.transport }
        return try ClearingFixture.batch(state)
    }
}

private let ledgerBusy = APIError.rejected(status: 503, problem: APIProblem(code: "LEDGER_BUSY", message: nil, title: nil, correlationId: nil, errors: nil), retryAfter: "1")

@MainActor struct ClearingWorkflowTests {
    @Test func preparationTellsNewBatchFromExistingBatch() async {
        for existing in [false, true] {
            let api = ClearingAPIStub(); api.existing = existing
            var refreshes = 0
            let vm = ClearingViewModel(user: SettlementDetailFixture.user(["FinanceOperator"]), repository: ClearingRepository(apiService: api)) { refreshes += 1 }
            vm.businessDate = Date(timeIntervalSince1970: 1797033600)
            await vm.prepare()
            #expect(vm.error == nil && vm.batches.count == 1 && refreshes == 1)
            #expect(vm.message == (existing ? L10n.clearingPreparedExisting : L10n.clearingPreparedMessage))
        }
    }
    @Test func busyLedgerShowsSpecificMessageAndRetriesTheSameCommand() async throws {
        let api = ClearingAPIStub(); api.state = .exported
        let vm = ClearingDetailViewModel(id: ClearingFixture.id, access: ClearingAccess(user: SettlementDetailFixture.user(["FinanceOperator"])), repository: ClearingRepository(apiService: api), balancesChanged: {})
        await vm.load(); await vm.generateStatement()
        api.busyOnce = true
        await vm.confirm()
        #expect(vm.error?.contains(L10n.clearingLedgerBusy) == true && vm.confirmationPending && vm.batch?.state == .exported)
        await vm.confirm()
        #expect(api.confirmationBodies == [ClearingFixture.statement, ClearingFixture.statement] && vm.batch?.state == .confirmed)

        let prepareAPI = ClearingAPIStub(); prepareAPI.busyPrepareOnce = true
        let list = ClearingViewModel(user: SettlementDetailFixture.user(["FinanceOperator"]), repository: ClearingRepository(apiService: prepareAPI), balancesChanged: {})
        list.businessDate = Date(timeIntervalSince1970: 1797033600)
        await list.prepare()
        #expect(list.error == L10n.clearingLedgerBusy && list.pending != nil)
        await list.prepare()
        #expect(prepareAPI.prepareRequests.count == 2 && prepareAPI.prepareRequests[0] == prepareAPI.prepareRequests[1] && list.pending == nil)
    }
    @Test func mismatchDemoIsSafelyRejectedAndKeepsTheRealStatement() async throws {
        let api = ClearingAPIStub(); api.state = .exported; api.rejectAltered = true
        var refreshes = 0
        let vm = ClearingDetailViewModel(id: ClearingFixture.id, access: ClearingAccess(user: SettlementDetailFixture.user(["FinanceOperator"])), repository: ClearingRepository(apiService: api)) { refreshes += 1 }
        await vm.load(); await vm.generateStatement()
        await vm.submitMismatchDemo()
        let sent = try #require(api.confirmationBodies.first)
        #expect(sent != ClearingFixture.statement)
        #expect(vm.message == L10n.clearingMismatchDemoRejected && vm.error?.contains(L10n.clearingMismatch) == true)
        #expect(vm.batch?.state == .exported && vm.batch?.reserved.amount == "12.34" && vm.batch?.paid.amount == "0.00")
        #expect(!vm.confirmationPending && refreshes == 0 && vm.statement?.data == ClearingFixture.statement)
        await vm.confirm()
        #expect(vm.batch?.state == .confirmed && api.confirmationBodies.last == ClearingFixture.statement && refreshes == 1)
    }
    @Test func mismatchDemoIsBlockedWhileARealConfirmationIsUncertain() async throws {
        let api = ClearingAPIStub(); api.state = .exported; api.loseConfirmationResponse = true
        let vm = ClearingDetailViewModel(id: ClearingFixture.id, access: ClearingAccess(user: SettlementDetailFixture.user(["FinanceOperator"])), repository: ClearingRepository(apiService: api), balancesChanged: {})
        await vm.load(); await vm.generateStatement(); await vm.confirm()
        #expect(vm.confirmationPending)
        await vm.submitMismatchDemo()
        #expect(api.confirmationBodies == [ClearingFixture.statement])
    }
    @Test func forbiddenConfirmationIsDefinitiveAndPaysNothing() async throws {
        let api = ClearingAPIStub(); api.state = .exported; api.forbidden = true
        var refreshes = 0, listReloads = 0
        let vm = ClearingDetailViewModel(id: ClearingFixture.id, access: ClearingAccess(user: SettlementDetailFixture.user(["FinanceOperator"])), repository: ClearingRepository(apiService: api),
                                         balancesChanged: { refreshes += 1 }, batchChanged: { listReloads += 1 })
        await vm.load(); await vm.generateStatement(); await vm.confirm()
        #expect(vm.error == L10n.youDoNotHavePermissionToPerformThisAction && !vm.confirmationPending)
        #expect(vm.batch?.state == .exported && vm.batch?.paid.amount == "0.00" && refreshes == 0 && listReloads == 0)
    }
    @Test func exportAndConfirmationRefreshTheBatchList() async throws {
        let api = ClearingAPIStub()
        var listReloads = 0
        let vm = ClearingDetailViewModel(id: ClearingFixture.id, access: ClearingAccess(user: SettlementDetailFixture.user(["FinanceOperator"])), repository: ClearingRepository(apiService: api),
                                         balancesChanged: {}, batchChanged: { listReloads += 1 })
        await vm.load(); await vm.exportPayout()
        #expect(listReloads == 1)
        await vm.generateStatement(); await vm.confirm()
        #expect(listReloads == 2 && vm.batch?.state == .confirmed)
    }
    @Test func mismatchDemoChangesOnlyOneAmount() throws {
        let original = try CSVArtifact(filename: "SYNTHETIC-statement.csv", response: ClearingFixture.csv(ClearingFixture.statement))
        let altered = try original.mismatchedForDemo()
        #expect(String(decoding: altered.data, as: UTF8.self) == "reference,currency,amount,source\r\nREF-1,USD,12.35,SYNTHETIC\r\n")
        #expect(altered.sha256 == ClearingFixture.hash(altered.data) && altered.filename.hasPrefix("MISMATCH-DEMO-"))
        #expect(original.data == ClearingFixture.statement)
        let noAmount = Data("reference,currency\r\nREF-1,USD\r\n".utf8)
        #expect(throws: ClearingDemoError.self) {
            try CSVArtifact(filename: "x.csv", response: ClearingFixture.csv(noAmount)).mismatchedForDemo()
        }
    }
    @Test func exportingReservesButDoesNotPayAndConfirmationRefreshesBalances() async throws {
        let api = ClearingAPIStub(), user = SettlementDetailFixture.user(["FinanceOperator"])
        var refreshes = 0
        let vm = ClearingDetailViewModel(id: ClearingFixture.id, access: ClearingAccess(user: user), repository: ClearingRepository(apiService: api)) { refreshes += 1 }
        await vm.load(); await vm.exportPayout()
        #expect(vm.batch?.state == .exported && vm.batch?.reserved.amount == "12.34" && vm.batch?.paid.amount == "0.00")
        #expect(vm.payout?.data == ClearingFixture.payout && refreshes == 0 && api.confirmationBodies.isEmpty)
        await vm.generateStatement()
        #expect(vm.statement?.filename.hasPrefix("SYNTHETIC-") == true && api.confirmationBodies.isEmpty)
        await vm.confirm()
        #expect(vm.batch?.state == .confirmed && vm.batch?.reserved.amount == "0.00" && vm.batch?.paid.amount == "12.34")
        #expect(refreshes == 1 && api.confirmationBodies == [ClearingFixture.statement])
        await vm.confirm(); #expect(api.confirmationBodies.count == 1)
    }
    @Test func ambiguousConfirmationRetainsExactBytesAndSuppressesDuplicateTaps() async throws {
        let api = ClearingAPIStub(); api.state = .exported
        let vm = ClearingDetailViewModel(id: ClearingFixture.id, access: ClearingAccess(user: SettlementDetailFixture.user(["FinanceOperator"])), repository: ClearingRepository(apiService: api), balancesChanged: {})
        await vm.load(); await vm.generateStatement()
        api.pauseConfirmation = true; api.loseConfirmationResponse = true
        let first = Task { await vm.confirm() }
        while api.confirmationGate == nil { await Task.yield() }
        await vm.confirm(); #expect(api.confirmationBodies.count == 1)
        api.confirmationGate?.resume(); await first.value
        #expect(vm.confirmationPending && vm.batch?.state == .exported && vm.error != nil)
        await vm.generateStatement(); #expect(api.simulateCount == 1)
        api.pauseConfirmation = false
        await vm.confirm()
        #expect(api.confirmationBodies == [ClearingFixture.statement, ClearingFixture.statement])
        #expect(!vm.confirmationPending && vm.batch?.state == .confirmed)
    }
    @Test func mismatchShowsRowsAndDoesNotConsumeReservations() async throws {
        let api = ClearingAPIStub(); api.state = .exported; api.mismatch = true
        var refreshes = 0
        let vm = ClearingDetailViewModel(id: ClearingFixture.id, access: ClearingAccess(user: SettlementDetailFixture.user(["FinanceOperator"])), repository: ClearingRepository(apiService: api)) { refreshes += 1 }
        await vm.load(); await vm.generateStatement(); await vm.confirm()
        #expect(vm.batch?.reserved.amount == "12.34" && vm.batch?.paid.amount == "0.00" && refreshes == 0)
        #expect(vm.error?.contains(L10n.clearingMismatch) == true && vm.error?.contains("AmountMismatch · Line 2") == true)
        #expect(!vm.confirmationPending)
    }
    @Test func preparationRetryKeepsOriginalDateCurrencyAndHandlesNoContent() async {
        let api = ClearingAPIStub(); api.failPrepare = true
        let vm = ClearingViewModel(user: SettlementDetailFixture.user(["FinanceOperator"]), repository: ClearingRepository(apiService: api), balancesChanged: {})
        vm.businessDate = Date(timeIntervalSince1970: 1797033600)
        await vm.prepare()
        let original = vm.pending
        vm.currency = .kwd; vm.businessDate = .distantPast
        api.failPrepare = false; api.noWork = true
        await vm.prepare()
        #expect(api.prepareRequests.count == 2 && api.prepareRequests[0] == api.prepareRequests[1] && original != nil)
        #expect(vm.pending == nil && vm.message == L10n.clearingNothingToPrepare)
    }
    @Test func schedulerCanExportButCannotSimulateOrConfirm() async throws {
        let api = ClearingAPIStub()
        let vm = ClearingDetailViewModel(id: ClearingFixture.id, access: ClearingAccess(user: SettlementDetailFixture.user(["Scheduler"])), repository: ClearingRepository(apiService: api), balancesChanged: {})
        await vm.load(); await vm.exportPayout(); await vm.generateStatement(); await vm.confirm()
        #expect(api.exportCount == 1 && api.simulateCount == 0 && api.confirmationBodies.isEmpty)
        #expect(!ClearingAccess(user: SettlementDetailFixture.user(["Payee", "Auditor"])).canRun)
    }
    @Test func downloadedCSVRequiresMatchingHashAndCSVContentType() throws {
        let data = ClearingFixture.statement
        #expect(try CSVArtifact(filename: "test.csv", response: ClearingFixture.csv(data)).data == data)
        #expect(throws: APIError.self) { try CSVArtifact(filename: "test.csv", response: ClearingFixture.csv(data), expectedHash: "bad") }
        #expect(throws: APIError.self) { try CSVArtifact(filename: "test.csv", response: APIDataResponse(data: data, status: 200, contentType: "text/html", sha256: ClearingFixture.hash(data))) }
    }
}
