import Foundation

@MainActor protocol SettlementDetailRepositoryProviding {
    func load(id: UUID, currency: LedgerCurrency, user: AuthenticatedUser) async throws -> SettlementDetail
    func trace(id: UUID, currency: LedgerCurrency, user: AuthenticatedUser) async throws -> SettlementDetail
}
@MainActor final class SettlementDetailRepository: SettlementDetailRepositoryProviding {
    private let apiService: any SettlementDetailAPIProviding
    init(apiService: any SettlementDetailAPIProviding) { self.apiService = apiService }
    func load(id: UUID, currency: LedgerCurrency, user: AuthenticatedUser) async throws -> SettlementDetail {
        try validate(try await apiService.settlementDetail(id: id), id: id, currency: currency, user: user)
    }
    func trace(id: UUID, currency: LedgerCurrency, user: AuthenticatedUser) async throws -> SettlementDetail {
        try validate(try await apiService.settlementTrace(id: id), id: id, currency: currency, user: user)
    }
    private func validate(_ detail: SettlementDetail, id: UUID, currency: LedgerCurrency, user: AuthenticatedUser) throws -> SettlementDetail {
        guard detail.id == id, detail.currency == currency else { throw APIError.invalidResponse }
        switch detail {
        case .own(let own):
            guard user.roles.contains("Payee"), user.partyId != nil,
                  own.allocations.allSatisfy({ $0.amount.currency == currency }),
                  own.trace.allSatisfy({ $0.result.currency == currency }) else { throw APIError.invalidResponse }
        case .full(let full):
            let global = !Set(user.roles).isDisjoint(with: ["FinanceOperator", "Auditor", "ConfigurationAdministrator"])
            let client = user.roles.contains("Integrator") && user.clientId == full.clientId
            guard global || client else { throw APIError.invalidResponse }
            let profile = full.snapshot.profile.content
            let money = [full.input.gross, profile.processorFixed] + [profile.processorFloor, profile.processorCap].compactMap { $0 }
            guard money.allSatisfy({ $0.currency == currency }), profile.currency == currency,
                  profile.profileId == full.input.profileId, profile.clientId == full.clientId,
                  profile.corporateCode == full.input.corporateCode,
                  full.snapshot.currencyExponent == currency.precision,
                  !full.resultHash.isEmpty,
                  full.allocations.allSatisfy({ $0.amount.currency == currency }),
                  full.trace.allSatisfy({ $0.base.currency == currency && $0.result.currency == currency }),
                  full.snapshot.rules.allSatisfy({ $0.content.currency == currency }),
                  full.snapshot.accounts.allSatisfy({ $0.currency == currency }),
                  Set(full.snapshot.accounts.map(\.id)).count == full.snapshot.accounts.count,
                  Set(full.snapshot.rules.map(\.id)).count == full.snapshot.rules.count else { throw APIError.invalidResponse }
            for allocation in full.allocations {
                guard let account = full.snapshot.accounts.first(where: { $0.id == allocation.accountId }),
                      account.partyId == allocation.partyId else { throw APIError.invalidResponse }
            }
        }
        return detail
    }
}
