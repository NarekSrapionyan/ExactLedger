import SwiftUI

struct ContentView: View {
    @Environment(\.ledgerTheme) private var theme
    @Bindable var viewModel: AuthViewModel
    let configurationRepository: any ConfigurationRepositoryProviding
    let clearingRepository: any ClearingRepositoryProviding
    let reportExportRepository: any ReportExportRepositoryProviding
    let overviewRepository: any OverviewRepositoryProviding
    let settlementsRepository: any SettlementsRepositoryProviding
    let settlementDetailRepository: any SettlementDetailRepositoryProviding
    let escrowRepository: any EscrowRepositoryProviding
    let reportsRepository: any ReportsRepositoryProviding
    let statementsRepository: any StatementsRepositoryProviding
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch viewModel.state {
            case .restoring:
                ProgressView(L10n.restoringYourSession)
            case .restoreFailed:
                VStack(spacing: 20) {
                    ContentUnavailableView(L10n.unableToRestoreSession, systemImage: "wifi.exclamationmark",
                                           description: Text(viewModel.message ?? L10n.pleaseTryAgain))
                    Button(L10n.tryAgain) { Task { await viewModel.restoreSession() } }
                        .buttonStyle(LedgerPrimaryButtonStyle())
                    Button(L10n.backToSignIn) { viewModel.signOut() }
                }
                .padding(24)
                .frame(maxWidth: 460)
            case .signedOut:
                SignInView(viewModel: viewModel)
            case let .signedIn(session):
                MainTabView(session: session, clearingRepository: clearingRepository, reportExportRepository: reportExportRepository, configurationRepository: configurationRepository, overviewRepository: overviewRepository,
                            settlementsRepository: settlementsRepository, settlementDetailRepository: settlementDetailRepository, escrowRepository: escrowRepository, reportsRepository: reportsRepository, statementsRepository: statementsRepository, signOut: viewModel.signOut)
                    .id(session.user.id + session.expiresAt.description)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(theme.background)
        .foregroundStyle(theme.ink)
        .tint(theme.accent)
        .task { await viewModel.restoreSession() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.checkSessionExpiry() }
        }
    }
}
