import SwiftUI

struct ContentView: View {
    @Bindable var viewModel: AuthViewModel
    let overviewRepository: any OverviewRepositoryProviding
    let settlementsRepository: any SettlementsRepositoryProviding
    let escrowRepository: any EscrowRepositoryProviding
    let reportsRepository: any ReportsRepositoryProviding
    let statementsRepository: any StatementsRepositoryProviding
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Group {
            switch viewModel.state {
            case .restoring:
                ProgressView("Restoring your session…")
            case .restoreFailed:
                VStack(spacing: 20) {
                    ContentUnavailableView("Unable to restore session", systemImage: "wifi.exclamationmark",
                                           description: Text(viewModel.message ?? "Please try again."))
                    Button("Try again") { Task { await viewModel.restoreSession() } }
                        .buttonStyle(LedgerPrimaryButtonStyle())
                    Button("Back to sign in") { viewModel.signOut() }
                }
                .padding(24)
                .frame(maxWidth: 460)
            case .signedOut:
                SignInView(viewModel: viewModel)
            case let .signedIn(session):
                MainTabView(session: session, overviewRepository: overviewRepository,
                            settlementsRepository: settlementsRepository, escrowRepository: escrowRepository, reportsRepository: reportsRepository, statementsRepository: statementsRepository, signOut: viewModel.signOut)
                    .id(session.user.id + session.expiresAt.description)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LedgerTheme.background)
        .foregroundStyle(LedgerTheme.ink)
        .tint(LedgerTheme.accent)
        .task { await viewModel.restoreSession() }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { viewModel.checkSessionExpiry() }
        }
    }
}
