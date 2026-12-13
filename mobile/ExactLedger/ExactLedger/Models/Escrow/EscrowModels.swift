import Foundation

enum EscrowState: String, Decodable, Sendable { case held = "Held", released = "Released", refunded = "Refunded" }

struct EscrowHold: Identifiable, Decodable, Equatable, Sendable {
    let id, settlementId, partyId: UUID
    let held, released: MoneyAmount
    let state: EscrowState
    let dueAtUtc: Date

    func isDue(at date: Date) -> Bool { state == .held && dueAtUtc <= date }
    func applying(_ release: EscrowRelease) -> EscrowHold {
        EscrowHold(id: id, settlementId: settlementId, partyId: partyId, held: held,
                   released: release.amount, state: .released, dueAtUtc: dueAtUtc)
    }
}

struct EscrowRelease: Decodable, Equatable, Sendable {
    let holdId, settlementId, partyId, journalEntryId: UUID
    let amount: MoneyAmount
    let releasedAtUtc: Date
}

enum EscrowStatusFilter: String, CaseIterable, Identifiable {
    case all, due, held, released, refunded
    var title: String {
        switch self {
        case .all: L10n.allStatuses
        case .due: L10n.due
        case .held: L10n.held
        case .released: L10n.released
        case .refunded: L10n.refunded
        }
    }
    var id: String { rawValue }
    func matches(_ hold: EscrowHold, at date: Date) -> Bool {
        switch self {
        case .all: true
        case .due: hold.isDue(at: date)
        case .held: hold.state == .held
        case .released: hold.state == .released
        case .refunded: hold.state == .refunded
        }
    }
}

extension EscrowState {
    var title: String {
        switch self {
        case .held: L10n.held
        case .released: L10n.released
        case .refunded: L10n.refunded
        }
    }
}
