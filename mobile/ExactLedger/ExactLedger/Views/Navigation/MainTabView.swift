import SwiftUI

struct MainTabView: View {
    @Environment(\.ledgerTheme) private var theme
    @State private var viewModel: MainNavigationViewModel
    let session: AuthSession
    let overviewRepository: any OverviewRepositoryProviding
    let settlementsRepository: any SettlementsRepositoryProviding
    let escrowRepository: any EscrowRepositoryProviding
    let reportsRepository: any ReportsRepositoryProviding
    let statementsRepository: any StatementsRepositoryProviding
    let signOut: () -> Void

    init(session: AuthSession, overviewRepository: any OverviewRepositoryProviding,
         settlementsRepository: any SettlementsRepositoryProviding, escrowRepository: any EscrowRepositoryProviding, reportsRepository: any ReportsRepositoryProviding, statementsRepository: any StatementsRepositoryProviding, signOut: @escaping () -> Void) {
        self.session = session
        self.overviewRepository = overviewRepository
        self.settlementsRepository = settlementsRepository
        self.escrowRepository = escrowRepository
        self.reportsRepository = reportsRepository
        self.statementsRepository = statementsRepository
        self.signOut = signOut
        _viewModel = State(initialValue: MainNavigationViewModel(user: session.user))
    }

    var body: some View {
        TabView(selection: $viewModel.selection) {
            ForEach(viewModel.tabs) { tab in
                content(tab)
                    .tabItem { Label(tab.title, systemImage: tab.symbol) }
                    .tag(tab)
            }
        }
        .tint(theme.accent)
    }

    @ViewBuilder
    private func content(_ tab: MainTab) -> some View {
        switch tab {
        case .overview:
            OverviewView(session: session, repository: overviewRepository, signOut: signOut) {
                viewModel.selection = .settlements
            }
        case .settlements:
            SettlementsView(user: session.user, repository: settlementsRepository)
        case .more:
            MoreView(session: session, signOut: signOut)
        case .escrow:
            EscrowView(user: session.user, repository: escrowRepository)
        case .reports:
            ReportsView(repository: reportsRepository)
        case .statements:
            StatementsView(user: session.user, repository: statementsRepository)
        }
    }
}

private struct MoreView: View {
    @Environment(\.ledgerTheme) private var theme
    let session: AuthSession
    let signOut: () -> Void
    @State private var showsAccount = false

    var body: some View {
        NavigationStack {
            List {
                Section(L10n.account) {
                    Button { showsAccount = true } label: {
                        Label(session.user.username, systemImage: "person.crop.circle")
                    }
                    Button(L10n.signOut, role: .destructive, action: signOut)
                }
                Section(L10n.preferences) {
                    NavigationLink { SettingsView() } label: { Label(L10n.settings, systemImage: "gearshape") }
                }
                Section(L10n.yourAccess) {
                    ForEach(session.user.roles, id: \.self) { Text(L10n.displayValue($0)) }
                }
            }
            .scrollContentBackground(.hidden).background(theme.background)
            .foregroundStyle(theme.ink).navigationTitle(L10n.more)
            .sheet(isPresented: $showsAccount) {
                AuthenticatedSessionView(session: session) { showsAccount = false; signOut() }
            }
        }
    }
}
