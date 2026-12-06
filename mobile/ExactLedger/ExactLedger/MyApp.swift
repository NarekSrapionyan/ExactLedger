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
                            Text("Mock data · Demo password: demo")
                                .font(.caption).foregroundStyle(LedgerTheme.secondary)
                                .frame(maxWidth: .infinity).padding(8).background(LedgerTheme.background)
                        }
                    }
            case let .failure(error):
                ContentUnavailableView("Unable to start", systemImage: "gearshape",
                                       description: Text(error.localizedDescription))
            }
        }
    }
}
