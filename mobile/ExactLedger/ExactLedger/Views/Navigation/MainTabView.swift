import SwiftUI

struct MainTabView: View {
    @Environment(\.ledgerTheme) private var theme
    @State private var balanceRevision = 0
    @State private var viewModel: MainNavigationViewModel
    let clearingRepository: any ClearingRepositoryProviding
    let reportExportRepository: any ReportExportRepositoryProviding
    let configurationRepository: any ConfigurationRepositoryProviding
    let session: AuthSession
    let overviewRepository: any OverviewRepositoryProviding
    let settlementsRepository: any SettlementsRepositoryProviding
    let settlementDetailRepository: any SettlementDetailRepositoryProviding
    let escrowRepository: any EscrowRepositoryProviding
    let reportsRepository: any ReportsRepositoryProviding
    let statementsRepository: any StatementsRepositoryProviding
    let signOut: () -> Void

    init(session: AuthSession, clearingRepository: any ClearingRepositoryProviding, reportExportRepository: any ReportExportRepositoryProviding, configurationRepository: any ConfigurationRepositoryProviding, overviewRepository: any OverviewRepositoryProviding,
         settlementsRepository: any SettlementsRepositoryProviding, settlementDetailRepository: any SettlementDetailRepositoryProviding, escrowRepository: any EscrowRepositoryProviding, reportsRepository: any ReportsRepositoryProviding, statementsRepository: any StatementsRepositoryProviding, signOut: @escaping () -> Void) {
        self.clearingRepository = clearingRepository
        self.reportExportRepository = reportExportRepository
        self.configurationRepository = configurationRepository
        self.session = session
        self.overviewRepository = overviewRepository
        self.settlementsRepository = settlementsRepository
        self.settlementDetailRepository = settlementDetailRepository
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
            OverviewView(refreshRevision: balanceRevision, session: session, repository: overviewRepository,
                         detailRepository: settlementDetailRepository, signOut: signOut) {
                viewModel.selection = .settlements
            }
        case .settlements:
            SettlementsView(user: session.user, repository: settlementsRepository, detailRepository: settlementDetailRepository)
        case .more:
            MoreView(balancesChanged: { balanceRevision += 1 }, clearingRepository: clearingRepository, reportExportRepository: reportExportRepository, configurationRepository: configurationRepository, session: session, signOut: signOut)
        case .escrow:
            EscrowView(user: session.user, repository: escrowRepository)
        case .reports:
            ReportsView(refreshRevision: balanceRevision, user: session.user, exportRepository: reportExportRepository, repository: reportsRepository)
        case .statements:
            StatementsView(refreshRevision: balanceRevision, exportRepository: reportExportRepository, user: session.user, repository: statementsRepository)
        }
    }
}

private struct MoreView: View {
    let balancesChanged: () -> Void
    @Environment(\.ledgerTheme) private var theme
    let clearingRepository: any ClearingRepositoryProviding
    let reportExportRepository: any ReportExportRepositoryProviding
    let configurationRepository: any ConfigurationRepositoryProviding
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
                if ClearingAccess(user: session.user).canRun {
                    Section(L10n.clearingTitle) {
                        NavigationLink { ClearingView(user: session.user, repository: clearingRepository, balancesChanged: balancesChanged) } label: {
                            Label(L10n.clearingTitle, systemImage: "building.columns")
                        }
                    }
                }
                if !FinancialExportKind.allowed(for: session.user).isEmpty {
                    NavigationLink { ReportExportView(user: session.user, repository: reportExportRepository) } label: {
                        Label(L10n.clearingReportExports, systemImage: "square.and.arrow.up")
                    }
                }
                if ConfigurationAccess(user: session.user).canRead {
                    Section(L10n.adminTitle) {
                        NavigationLink { ConfigurationView(user: session.user, repository: configurationRepository) } label: {
                            Label(L10n.adminTitle, systemImage: "slider.horizontal.3")
                        }
                    }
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
