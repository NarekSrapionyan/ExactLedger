import Foundation
@testable import AuthTestSupport

extension MockAPIService: EscrowAPIProviding {
    func escrowHolds(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> [EscrowHold] {
        try await delay()
        let user = try authenticatedUser()
        let access = OverviewAccess(user: user)
        guard access.canReadBalances else { throw rejected(403, "FORBIDDEN") }
        guard offset >= 0, (1...100).contains(limit) else { throw rejected(400, "INVALID_REQUEST") }
        if scenario == .escrowErrorOnce && !hasFailedEscrow {
            hasFailedEscrow = true
            throw APIError.transport
        }
        let holds = try escrowFixtures().filter {
            (currency == nil || $0.held.currency == currency) && (!access.ownBalancesOnly || $0.partyId == user.partyId)
        }
        return Array(holds.dropFirst(offset).prefix(limit))
    }

    func releaseEscrow(id: UUID) async throws -> EscrowRelease {
        try await delay()
        let user = try authenticatedUser()
        guard !Set(user.roles).isDisjoint(with: ["FinanceOperator", "Scheduler"]) else { throw rejected(403, "FORBIDDEN") }
        if let receipt = escrowReceipts[id] { return receipt }
        guard let hold = try escrowFixtures().first(where: { $0.id == id }) else { throw rejected(404, "NOT_FOUND") }
        guard hold.state == .held else { throw rejected(409, "HOLD_NOT_RELEASABLE") }
        guard hold.isDue(at: now()) else { throw rejected(409, "HOLD_NOT_DUE") }
        if scenario == .escrowReleaseErrorOnce && !hasFailedEscrowRelease {
            hasFailedEscrowRelease = true
            throw APIError.transport
        }
        let receipt = EscrowRelease(holdId: hold.id, settlementId: hold.settlementId, partyId: hold.partyId,
                                    journalEntryId: UUID(), amount: hold.held, releasedAtUtc: now())
        escrowReceipts[id] = receipt
        return receipt
    }

    func releasedEscrow(currency: LedgerCurrency, partyId: UUID?) throws -> MoneyAmount {
        try escrowReceipts.values.filter { $0.amount.currency == currency && (partyId == nil || $0.partyId == partyId) }
            .reduce(.zero(currency)) { try $0.adding($1.amount) }
    }

    private func escrowFixtures() throws -> [EscrowHold] {
        guard scenario != .empty else { return [] }
        var holds: [EscrowHold] = []
        for (currencyIndex, currency) in LedgerCurrency.allCases.enumerated() {
            let amounts: [String]
            switch currency {
            case .usd: amounts = ["10.25", "4699.75"]
            case .jpy: amounts = ["600", "8400"]
            case .kwd: amounts = ["1.025", "469.975"]
            }
            for index in 0..<8 {
                let number = currencyIndex * 8 + index + 1
                let id = UUID(uuidString: String(format: "40000000-0000-0000-0000-%012d", number))!
                let party = index % 2 == 0 ? sellerID : partnerID
                let state: EscrowState = index < 4 ? .held : (index < 6 ? .released : .refunded)
                let amount = try MoneyAmount(amount: amounts[index % 2], currency: currency)
                let days: Double = index < 2 ? -2 : (index < 4 ? 14 : -30)
                let hold = EscrowHold(id: id,
                    settlementId: UUID(uuidString: String(format: "20000000-0000-0000-0000-%012d", currencyIndex + 1))!,
                    partyId: party, held: amount, released: state == .released ? amount : .zero(currency),
                    state: state, dueAtUtc: fixtureDate.addingTimeInterval(days * 86400))
                holds.append(escrowReceipts[id].map { hold.applying($0) } ?? hold)
            }
        }
        return holds.sorted { $0.dueAtUtc == $1.dueAtUtc ? $0.id.uuidString < $1.id.uuidString : $0.dueAtUtc < $1.dueAtUtc }
    }
}
