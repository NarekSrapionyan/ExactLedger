import Foundation
import Observation

@MainActor @Observable final class SettlementDetailViewModel {
    private(set) var detail: SettlementDetail?
    private(set) var traceDetail: SettlementDetail?
    private(set) var isLoading = false
    private(set) var isLoadingTrace = false
    private(set) var errorMessage: String?
    private(set) var traceError: String?
    let id: UUID
    @ObservationIgnored private let currency: LedgerCurrency
    @ObservationIgnored private let user: AuthenticatedUser
    @ObservationIgnored private let repository: any SettlementDetailRepositoryProviding
    @ObservationIgnored private var generation = 0
    @ObservationIgnored private var traceGeneration = 0

    init(item: SettlementListItem, user: AuthenticatedUser, repository: any SettlementDetailRepositoryProviding) {
        id = item.id; currency = item.currency; self.user = user; self.repository = repository
    }
    func load() async {
        generation += 1; traceGeneration += 1
        let attempt = generation
        detail = nil; traceDetail = nil; errorMessage = nil; traceError = nil; isLoadingTrace = false; isLoading = true
        defer { if attempt == generation { isLoading = false } }
        do {
            let result = try await repository.load(id: id, currency: currency, user: user)
            try Task.checkCancellation()
            guard attempt == generation else { return }
            detail = result
        } catch is CancellationError { return }
        catch { if attempt == generation { errorMessage = message(error) } }
    }
    func loadTrace() async {
        guard let detail else { return }
        traceGeneration += 1
        let attempt = traceGeneration, parent = generation
        isLoadingTrace = true; traceDetail = nil; traceError = nil
        defer { if attempt == traceGeneration { isLoadingTrace = false } }
        do {
            let result = try await repository.trace(id: id, currency: currency, user: user)
            try Task.checkCancellation()
            guard attempt == traceGeneration, parent == generation else { return }
            switch (detail, result) {
            case (.full(let original), .full(let trace)):
                guard original.resultHash == trace.resultHash, original.journalEntryId == trace.journalEntryId else { throw APIError.invalidResponse }
            case (.own, .own): break
            default: throw APIError.invalidResponse
            }
            traceDetail = result
        } catch is CancellationError { return }
        catch { if attempt == traceGeneration, parent == generation { traceError = message(error) } }
    }
    private func message(_ error: Error) -> String {
        if case APIError.rejected(status: 404, problem: _, retryAfter: _) = error { return L10n.settlementNotAvailable }
        return error.localizedDescription
    }
}

struct SettlementAllocationGroup: Identifiable {
    let id: String
    let lineId: String
    let partyId: UUID?
    var items: [SettlementAllocation]
}
extension SettlementDetailViewModel {
    var allocationGroups: [SettlementAllocationGroup] {
        guard case .full(let full) = detail else { return [] }
        var groups: [SettlementAllocationGroup] = []
        for item in full.allocations {
            let key = item.lineId + ":" + (item.partyId?.uuidString ?? "")
            if let index = groups.firstIndex(where: { $0.id == key }) { groups[index].items.append(item) }
            else { groups.append(SettlementAllocationGroup(id: key, lineId: item.lineId, partyId: item.partyId, items: [item])) }
        }
        return groups
    }
}
