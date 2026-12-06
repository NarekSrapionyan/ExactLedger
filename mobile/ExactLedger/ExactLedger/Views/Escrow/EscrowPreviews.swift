#if DEBUG
import SwiftUI

@MainActor
struct PreviewEscrowRepository: EscrowRepositoryProviding {
    func load(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> [EscrowHold] {
        guard offset == 0 else { return [] }
        let currency = currency ?? .usd
        let amount = try MoneyAmount(amount: currency == .jpy ? "600" : (currency == .kwd ? "1.025" : "10.25"), currency: currency)
        return [EscrowHold(id: UUID(), settlementId: UUID(), partyId: UUID(), held: amount,
                           released: .zero(currency), state: .held, dueAtUtc: Date().addingTimeInterval(-86400))]
    }
    func release(_ hold: EscrowHold) async throws -> EscrowRelease {
        EscrowRelease(holdId: hold.id, settlementId: hold.settlementId, partyId: hold.partyId,
                      journalEntryId: UUID(), amount: hold.held, releasedAtUtc: Date())
    }
}

#Preview("Escrow · Finance") {
    EscrowView(user: AuthenticatedUser(id: "preview", username: "finance", roles: ["FinanceOperator"], clientId: nil, partyId: nil),
               repository: PreviewEscrowRepository())
}
#endif
