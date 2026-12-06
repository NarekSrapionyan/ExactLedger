import Foundation
import Observation

@MainActor @Observable
final class StatementsViewModel {
    var currency: LedgerCurrency = .usd
    private(set) var records: [StatementEntry] = []
    private(set) var totals: [String: MoneyAmount] = [:]
    private(set) var recordCount = 0
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    private(set) var errorMessage: String?
    private(set) var pageErrorMessage: String?
    private(set) var loadedAt: Date?
    @ObservationIgnored private let repository: any StatementsRepositoryProviding
    @ObservationIgnored private var generation = 0
    private var loadedSelection: String?
    var selection: String { currency.rawValue }
    var hasMore: Bool { records.count < recordCount }
    var isCurrent: Bool { loadedSelection == selection }

    private let partyId: UUID?

    init(partyId: UUID?, repository: any StatementsRepositoryProviding) { self.repository = repository; self.partyId = partyId }

    func reload() async {
        generation += 1
        let attempt = generation, selected = selection
        let requestedCurrency = currency
        records = []; totals = [:]; recordCount = 0; loadedAt = nil
        errorMessage = nil; pageErrorMessage = nil; isLoading = true; isLoadingMore = false
        defer { if generation == attempt { isLoading = false } }
        do {
            guard let partyId else { throw StatementAccessError.missingParty }
            let page = try await repository.load(partyId: partyId, currency: requestedCurrency, offset: 0, limit: 20)
            try Task.checkCancellation()
            guard attempt == generation, selected == selection else { return }
            records = page.records; totals = page.totals; recordCount = page.recordCount
            loadedSelection = selected; loadedAt = Date()
        } catch is CancellationError { return }
        catch {
            guard attempt == generation, selected == selection else { return }
            errorMessage = error.localizedDescription
        }
    }

    func loadMore() async {
        guard hasMore, isCurrent, !isLoading, !isLoadingMore else { return }
        let attempt = generation, selected = selection
        isLoadingMore = true; pageErrorMessage = nil
        defer { if generation == attempt { isLoadingMore = false } }
        do {
            guard let partyId else { throw StatementAccessError.missingParty }
            let page = try await repository.load(partyId: partyId, currency: currency, offset: records.count, limit: 20)
            try Task.checkCancellation()
            guard attempt == generation, selected == selection else { return }
            guard page.recordCount == recordCount, page.totals == totals,
                  Set(records.map(\.id)).isDisjoint(with: page.records.map(\.id)) else {
                pageErrorMessage = "The statement changed while loading. Refresh to load the latest records and totals."
                return
            }
            records += page.records
        } catch is CancellationError { return }
        catch {
            guard attempt == generation, selected == selection else { return }
            pageErrorMessage = error.localizedDescription
        }
    }
}

private enum StatementAccessError: LocalizedError {
    case missingParty
    var errorDescription: String? { "Your account has no beneficiary assigned. Contact your administrator to access statements." }
}
