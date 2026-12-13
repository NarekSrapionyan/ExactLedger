import Foundation
import Observation

@MainActor
@Observable
final class OverviewViewModel {
    var currency: LedgerCurrency = .usd
    let access: OverviewAccess
    private(set) var snapshot: OverviewSnapshot?
    private(set) var isLoading = false
    private(set) var errorMessage: String?
    @ObservationIgnored private let repository: any OverviewRepositoryProviding
    @ObservationIgnored private var generation = 0

    init(user: AuthenticatedUser, repository: any OverviewRepositoryProviding) {
        access = OverviewAccess(user: user)
        self.repository = repository
    }

    func load() async {
        generation += 1
        let attempt = generation, selectedCurrency = currency
        snapshot = nil
        errorMessage = nil
        isLoading = true
        defer { if attempt == generation { isLoading = false } }
        do {
            let result = try await repository.load(currency: selectedCurrency, access: access)
            try Task.checkCancellation()
            guard attempt == generation, selectedCurrency == currency else { return }
            snapshot = result
        } catch is CancellationError { return }
        catch {
            guard attempt == generation, selectedCurrency == currency else { return }
            errorMessage = error.localizedDescription
        }
    }
}
