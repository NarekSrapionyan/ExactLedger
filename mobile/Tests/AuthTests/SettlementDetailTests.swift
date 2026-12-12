import Foundation
import Testing
@testable import AuthTestSupport

@MainActor private final class DetailAPIStub: SettlementDetailAPIProviding {
    var detail: SettlementDetail
    var traceResult: SettlementDetail
    var fails = false
    var traceFails = false
    var failure: any Error = APIError.transport
    var traceFailure: any Error = APIError.transport
    var detailsRequested: [UUID] = []
    var tracesRequested: [UUID] = []
    init(_ detail: SettlementDetail) { self.detail = detail; traceResult = detail }
    func settlementDetail(id: UUID) async throws -> SettlementDetail {
        detailsRequested.append(id)
        if fails { throw failure }
        return detail
    }
    func settlementTrace(id: UUID) async throws -> SettlementDetail {
        tracesRequested.append(id)
        if traceFails { throw traceFailure }
        return traceResult
    }
}

@MainActor struct SettlementDetailTests {
    @Test func storedVersionsAllocationsAndLargeTraceFractionsDecodeExactly() throws {
        let detail = try SettlementDetailFixture.decode(SettlementDetailFixture.full)
        guard case .full(let full) = detail else { Issue.record("Expected full response"); return }
        #expect(full.snapshot.profile.content.version == 4)
        #expect(full.snapshot.rules.first?.content.version == 2)
        #expect(full.snapshot.profile.content.processorFloor == nil)
        #expect(full.snapshot.profile.content.processorCap?.amount == "20.00")
        #expect(full.allocations.count == 5)
        #expect(full.trace.first?.numerator == "2099500000000000000000000000000000000000000")
        #expect(full.trace.first?.tieBreakOrder == ["seller", "other"])
    }
    @Test func financeAndAuditorGetStoredDetailAndSeparateTrace() async throws {
        for role in ["FinanceOperator", "Auditor"] {
            let api = DetailAPIStub(try SettlementDetailFixture.decode(SettlementDetailFixture.full))
            let model = SettlementDetailViewModel(item: SettlementDetailFixture.item, user: SettlementDetailFixture.user([role]), repository: SettlementDetailRepository(apiService: api))
            await model.load()
            #expect(model.detail != nil && model.errorMessage == nil)
            #expect(api.tracesRequested.isEmpty)
            #expect(model.allocationGroups.count == 4)
            #expect(model.allocationGroups.last?.items.map(\.component) == ["Payable", "Escrow"])
            await model.loadTrace()
            #expect(model.traceDetail != nil && model.traceError == nil)
            #expect(api.detailsRequested == [SettlementDetailFixture.id])
            #expect(api.tracesRequested == [SettlementDetailFixture.id])
        }
    }
    @Test func payeeUsesRestrictedPayloadAndNeverBuildsFullGroups() async throws {
        let api = DetailAPIStub(try SettlementDetailFixture.decode(SettlementDetailFixture.own))
        let model = SettlementDetailViewModel(item: SettlementDetailFixture.item, user: SettlementDetailFixture.user(["Payee"]), repository: SettlementDetailRepository(apiService: api))
        await model.load(); await model.loadTrace()
        guard case .own(let own) = model.detail, case .own(let trace) = model.traceDetail else {
            Issue.record("Payee must retain restricted payloads"); return
        }
        #expect(model.allocationGroups.isEmpty)
        #expect(own.allocations.count == 2)
        #expect(trace.trace.first?.result.amount == "188.95")
    }
    @Test func unexpectedFullResponseIsRejectedForPayeeIncludingMixedUnownedClient() async throws {
        let api = DetailAPIStub(try SettlementDetailFixture.decode(SettlementDetailFixture.full))
        let repo = SettlementDetailRepository(apiService: api)
        for roles in [["Payee"], ["Payee", "Integrator"]] {
            await #expect(throws: APIError.self) {
                try await repo.load(id: SettlementDetailFixture.id, currency: .usd, user: SettlementDetailFixture.user(roles, client: "other-client"))
            }
            await #expect(throws: APIError.self) {
                try await repo.trace(id: SettlementDetailFixture.id, currency: .usd, user: SettlementDetailFixture.user(roles, client: "other-client"))
            }
        }
        let allowed = try await repo.load(id: SettlementDetailFixture.id, currency: .usd, user: SettlementDetailFixture.user(["Payee", "Integrator"], client: "client-a"))
        guard case .full = allowed else { Issue.record("Owning integrator retains full access"); return }
    }
    @Test func inconsistentIdentityOrCurrencyFailsWithoutPresentingData() async throws {
        let api = DetailAPIStub(try SettlementDetailFixture.decode(SettlementDetailFixture.full))
        let repo = SettlementDetailRepository(apiService: api)
        await #expect(throws: APIError.self) { try await repo.load(id: UUID(), currency: .usd, user: SettlementDetailFixture.user(["FinanceOperator"])) }
        await #expect(throws: APIError.self) { try await repo.load(id: SettlementDetailFixture.id, currency: .kwd, user: SettlementDetailFixture.user(["FinanceOperator"])) }
    }
    @Test func retryAndTraceFailuresPreserveDetailAndRejectScopeChanges() async throws {
        let api = DetailAPIStub(try SettlementDetailFixture.decode(SettlementDetailFixture.full))
        let model = SettlementDetailViewModel(item: SettlementDetailFixture.item, user: SettlementDetailFixture.user(["FinanceOperator", "Payee"]), repository: SettlementDetailRepository(apiService: api))
        api.fails = true
        await model.load()
        #expect(model.detail == nil && model.errorMessage != nil && !model.isLoading)
        api.fails = false
        await model.load()
        api.traceFails = true
        await model.loadTrace()
        #expect(model.detail != nil && model.traceDetail == nil && model.traceError != nil)
        api.traceFails = false
        api.traceResult = try SettlementDetailFixture.decode(SettlementDetailFixture.own)
        await model.loadTrace()
        #expect(model.traceDetail == nil && model.traceError != nil)
        api.traceResult = api.detail
        await model.loadTrace()
        #expect(model.traceDetail != nil && model.traceError == nil)
    }
    @Test func deniedDetailShowsAccessMessageWithoutDataAndRetryRecovers() async throws {
        let expected: [(Int, String)] = [(401, L10n.yourSessionHasExpiredSignInAgainToContinue),
                                         (403, L10n.youDoNotHavePermissionToPerformThisAction),
                                         (404, L10n.settlementNotAvailable)]
        for (status, message) in expected {
            let api = DetailAPIStub(try SettlementDetailFixture.decode(SettlementDetailFixture.full))
            let model = SettlementDetailViewModel(item: SettlementDetailFixture.item, user: SettlementDetailFixture.user(["FinanceOperator"]),
                                                  repository: SettlementDetailRepository(apiService: api))
            api.fails = true
            api.failure = APIError.rejected(status: status, problem: nil, retryAfter: nil)
            await model.load()
            #expect(model.detail == nil && model.traceDetail == nil && !model.isLoading)
            #expect(model.errorMessage == message)
            #expect(model.errorMessage?.contains(SettlementDetailFixture.id.uuidString) == false)
            #expect(api.tracesRequested.isEmpty)
            api.fails = false
            await model.load()
            #expect(model.detail != nil && model.errorMessage == nil)
        }
    }
    @Test func deniedTraceKeepsLoadedDetailAndRetryRecovers() async throws {
        for (status, message) in [(401, L10n.yourSessionHasExpiredSignInAgainToContinue),
                                  (403, L10n.youDoNotHavePermissionToPerformThisAction),
                                  (404, L10n.settlementNotAvailable)] {
            for fixture in [SettlementDetailFixture.full, SettlementDetailFixture.own] {
                let payee = fixture == SettlementDetailFixture.own
                let api = DetailAPIStub(try SettlementDetailFixture.decode(fixture))
                let model = SettlementDetailViewModel(item: SettlementDetailFixture.item,
                                                      user: SettlementDetailFixture.user([payee ? "Payee" : "Auditor"]),
                                                      repository: SettlementDetailRepository(apiService: api))
                await model.load()
                api.traceFails = true
                api.traceFailure = APIError.rejected(status: status, problem: nil, retryAfter: nil)
                await model.loadTrace()
                #expect(model.detail != nil && model.traceDetail == nil && !model.isLoadingTrace)
                #expect(model.traceError == message)
                api.traceFails = false
                await model.loadTrace()
                #expect(model.traceDetail != nil && model.traceError == nil)
            }
        }
    }
    @Test func malformedFullShapeDoesNotFallBackToPayee() throws {
        var object = try #require(JSONSerialization.jsonObject(with: SettlementDetailFixture.full) as? [String: Any])
        object.removeValue(forKey: "snapshot")
        let invalid = try JSONSerialization.data(withJSONObject: object)
        #expect(throws: (any Error).self) { try SettlementDetailFixture.decode(invalid) }
    }
}
