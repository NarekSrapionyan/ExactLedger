import Foundation
import Observation

enum MainTab: String, CaseIterable, Identifiable {
    case overview, settlements, escrow, reports, statements, more
    var id: String { rawValue }
    var title: String {
        switch self {
        case .overview: L10n.overview
        case .settlements: L10n.settlements
        case .escrow: L10n.escrow
        case .reports: L10n.reports
        case .statements: L10n.statements
        case .more: L10n.more
        }
    }
    var symbol: String {
        switch self {
        case .overview: "square.grid.2x2"
        case .settlements: "list.bullet.rectangle"
        case .escrow: "lock.shield"
        case .reports: "chart.bar.doc.horizontal"
        case .statements: "doc.text"
        case .more: "ellipsis.circle"
        }
    }
}

@MainActor
@Observable
final class MainNavigationViewModel {
    var selection: MainTab = .overview
    let tabs: [MainTab]

    init(user: AuthenticatedUser) {
        let roles = Set(user.roles)
        let access = OverviewAccess(user: user)
        // Match the simplified Payee navigation only when it is their sole role.
        if roles == ["Payee"] {
            tabs = [.overview, .settlements, .escrow, .statements]
        } else {
            var result: [MainTab] = [.overview]
            if access.canReadSettlements { result.append(.settlements) }
            if access.canReadBalances {
                result.append(.escrow)
                result.append(roles.isDisjoint(with: ["FinanceOperator", "Auditor"]) ? .statements : .reports)
            }
            result.append(.more)
            tabs = result
        }
    }
}
