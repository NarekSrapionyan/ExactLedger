import SwiftUI

@main struct MyApp: App {
    @State private var container = Result { try AppContainer() }

    var body: some Scene {
        WindowGroup {
            switch container {
            case let .success(container):
                ContentView(viewModel: container.authViewModel, overviewRepository: container.overviewRepository,
                            settlementsRepository: container.settlementsRepository, escrowRepository: container.escrowRepository, reportsRepository: container.reportsRepository, statementsRepository: container.statementsRepository)
                    .safeAreaInset(edge: .top, spacing: 0) {
                        if container.usesMockData {
                            MockModeBanner()
                        }
                    }
                    .modifier(LedgerAppearance())
            case let .failure(error):
                ContentUnavailableView(L10n.unableToStart, systemImage: "gearshape",
                                       description: Text(error.localizedDescription))
            }
        }
    }
}

private struct MockModeBanner: View {
    @Environment(\.ledgerTheme) private var theme
    var body: some View {
        Text(L10n.mockDataDemoPasswordDemo)
            .font(.caption).foregroundStyle(theme.secondary)
            .frame(maxWidth: .infinity).padding(8).background(theme.background)
    }
}
