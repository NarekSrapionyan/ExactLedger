import Foundation

@MainActor
protocol SettlementsRepositoryProviding {
    func load(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> SettlementPage
}

@MainActor
final class SettlementsRepository: SettlementsRepositoryProviding {
    private let apiService: any SettlementsAPIProviding
    init(apiService: any SettlementsAPIProviding) { self.apiService = apiService }

    func load(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> SettlementPage {
        let page = try await apiService.settlements(currency: currency, offset: offset, limit: limit)
        try Task.checkCancellation()
        guard page.offset == offset, page.limit == limit, page.items.count <= limit,
              !page.hasMore || !page.items.isEmpty,
              Set(page.items.map(\.id)).count == page.items.count else { throw APIError.invalidResponse }
        for item in page.items {
            guard currency == nil || item.currency == currency,
                  item.gross.map({ $0.currency == item.currency }) ?? true,
                  item.allocations?.allSatisfy({ $0.amount.currency == item.currency }) ?? true,
                  item.gross != nil || item.allocations != nil else { throw APIError.invalidResponse }
        }
        return page
    }
}
