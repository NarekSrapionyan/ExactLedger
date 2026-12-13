import Foundation

@MainActor
protocol EscrowRepositoryProviding {
    func load(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> [EscrowHold]
    func release(_ hold: EscrowHold) async throws -> EscrowRelease
}

@MainActor
final class EscrowRepository: EscrowRepositoryProviding {
    private let apiService: any EscrowAPIProviding
    init(apiService: any EscrowAPIProviding) { self.apiService = apiService }

    func load(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> [EscrowHold] {
        let items = try await apiService.escrowHolds(currency: currency, offset: offset, limit: limit)
        guard items.count <= limit, Set(items.map(\.id)).count == items.count,
              items.allSatisfy({ hold in
                  (currency == nil || hold.held.currency == currency) &&
                  !hold.held.amount.hasPrefix("-") && hold.held != .zero(hold.held.currency) &&
                  hold.released == (hold.state == .released ? hold.held : .zero(hold.held.currency))
              }) else { throw APIError.invalidResponse }
        return items
    }

    func release(_ hold: EscrowHold) async throws -> EscrowRelease {
        let result = try await apiService.releaseEscrow(id: hold.id)
        guard result.holdId == hold.id, result.settlementId == hold.settlementId,
              result.partyId == hold.partyId, result.amount == hold.held else { throw APIError.invalidResponse }
        return result
    }
}
