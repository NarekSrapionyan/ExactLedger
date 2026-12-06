import Foundation
import Observation

@MainActor @Observable
final class EscrowViewModel {
    var currency: LedgerCurrency?
    var status: EscrowStatusFilter = .all
    var pendingRelease: EscrowHold?
    private(set) var items: [EscrowHold] = []
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    private(set) var hasMore = false
    private(set) var errorMessage: String?
    private(set) var pageErrorMessage: String?
    private(set) var isReleasing = false
    private(set) var releaseError: String?
    private(set) var receipt: EscrowRelease?
    let canRelease: Bool
    @ObservationIgnored private let repository: any EscrowRepositoryProviding
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var generation = 0
    private var loadedCurrency: LedgerCurrency?
    private let pageSize = 20

    init(user: AuthenticatedUser, repository: any EscrowRepositoryProviding, now: @escaping () -> Date = Date.init) {
        canRelease = !Set(user.roles).isDisjoint(with: ["FinanceOperator", "Scheduler"])
        self.repository = repository
        self.now = now
    }

    var visibleItems: [EscrowHold] {
        guard loadedCurrency == currency else { return [] }
        return items.filter { status.matches($0, at: now()) }
    }
    func isDue(_ hold: EscrowHold) -> Bool { hold.isDue(at: now()) }

    func reload() async {
        guard !isReleasing else { return }
        generation += 1
        let attempt = generation, requestedCurrency = currency
        items = []; hasMore = false; errorMessage = nil; pageErrorMessage = nil
        isLoading = true; isLoadingMore = false
        defer { if generation == attempt { isLoading = false } }
        do {
            let page = try await repository.load(currency: requestedCurrency, offset: 0, limit: pageSize)
            try Task.checkCancellation()
            guard attempt == generation, requestedCurrency == currency else { return }
            items = page; hasMore = page.count == pageSize; loadedCurrency = requestedCurrency
        } catch is CancellationError { return }
        catch {
            guard attempt == generation, requestedCurrency == currency else { return }
            errorMessage = error.localizedDescription
        }
    }

    func loadMore() async {
        guard !isLoading, !isLoadingMore, !isReleasing, hasMore, loadedCurrency == currency else { return }
        let attempt = generation, requestedCurrency = currency
        isLoadingMore = true; pageErrorMessage = nil
        defer { if generation == attempt { isLoadingMore = false } }
        do {
            let page = try await repository.load(currency: requestedCurrency, offset: items.count, limit: pageSize)
            try Task.checkCancellation()
            guard attempt == generation, requestedCurrency == currency else { return }
            guard Set(items.map(\.id)).isDisjoint(with: page.map(\.id)) else { throw APIError.invalidResponse }
            items += page; hasMore = page.count == pageSize
        } catch is CancellationError { return }
        catch {
            guard attempt == generation, requestedCurrency == currency else { return }
            pageErrorMessage = error.localizedDescription
        }
    }

    func prepareRelease(_ hold: EscrowHold) {
        guard canRelease, isDue(hold), !isReleasing else { return }
        releaseError = nil; receipt = nil; pendingRelease = hold
    }

    func confirmRelease() async {
        guard let hold = pendingRelease, canRelease, isDue(hold), !isReleasing, receipt == nil else { return }
        // Invalidate older reads so they cannot restore a Held row after a completed release.
        generation += 1; isLoading = false; isLoadingMore = false
        isReleasing = true; releaseError = nil
        defer { isReleasing = false }
        do {
            let result = try await repository.release(hold)
            receipt = result
            items = items.map { $0.id == hold.id ? $0.applying(result) : $0 }
        } catch let APIError.rejected(status, problem, _) where status == 409 {
            switch problem?.code {
            case "HOLD_NOT_DUE": releaseError = "This hold is not due according to the server. Refresh the list before trying again."
            case "PARTY_NOT_ACTIVE", "ACCOUNT_NOT_POSTABLE": releaseError = "The beneficiary or account is inactive. This hold cannot be released yet."
            default: releaseError = "This hold can no longer be released. Close this sheet and refresh the list."
            }
        } catch {
            releaseError = "Release could not be confirmed. You can retry safely; a hold is released only once. \(error.localizedDescription)"
        }
    }
}
