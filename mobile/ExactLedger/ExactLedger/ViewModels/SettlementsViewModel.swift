import Foundation
import Observation

@MainActor
@Observable
final class SettlementsViewModel {
    var filter: SettlementFilter = .all
    var searchText = ""
    private(set) var items: [SettlementListItem] = []
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    private(set) var hasMore = false
    private(set) var errorMessage: String?
    private(set) var pageErrorMessage: String?
    private(set) var loadedFilter: SettlementFilter?
    @ObservationIgnored private let repository: any SettlementsRepositoryProviding
    @ObservationIgnored private var generation = 0
    private let pageSize = 20

    init(repository: any SettlementsRepositoryProviding) { self.repository = repository }

    var visibleItems: [SettlementListItem] {
        guard loadedFilter == filter else { return [] }
        let term = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return items }
        return items.filter { item in
            [item.tradeId, item.clientId, item.id.uuidString, item.currency.rawValue]
                .compactMap { $0 }.contains { $0.localizedCaseInsensitiveContains(term) }
        }
    }

    func loadIfNeeded() async {
        guard loadedFilter != filter else { return }
        await reload()
    }

    func reload() async {
        generation += 1
        let attempt = generation
        let requestedFilter = filter
        items = []
        loadedFilter = nil
        hasMore = false
        errorMessage = nil
        pageErrorMessage = nil
        isLoading = true
        isLoadingMore = false
        defer { if generation == attempt { isLoading = false } }
        do {
            let page = try await repository.load(currency: requestedFilter.currency, offset: 0, limit: pageSize)
            try Task.checkCancellation()
            guard generation == attempt, requestedFilter == filter else { return }
            items = page.items
            hasMore = page.hasMore
            loadedFilter = requestedFilter
        } catch is CancellationError { return }
        catch {
            guard generation == attempt, requestedFilter == filter else { return }
            errorMessage = error.localizedDescription
        }
    }

    func loadMore() async {
        guard !isLoading, !isLoadingMore, hasMore, loadedFilter == filter else { return }
        let attempt = generation
        let requestedFilter = filter
        isLoadingMore = true
        pageErrorMessage = nil
        defer { if generation == attempt { isLoadingMore = false } }
        do {
            let page = try await repository.load(currency: requestedFilter.currency, offset: items.count, limit: pageSize)
            try Task.checkCancellation()
            guard generation == attempt, requestedFilter == filter else { return }
            // A changing live page must not silently duplicate rows or skip the retry offset.
            guard Set(items.map(\.id)).isDisjoint(with: page.items.map(\.id)) else { throw APIError.invalidResponse }
            items += page.items
            hasMore = page.hasMore
        } catch is CancellationError { return }
        catch {
            guard generation == attempt, requestedFilter == filter else { return }
            pageErrorMessage = error.localizedDescription
        }
    }
}
