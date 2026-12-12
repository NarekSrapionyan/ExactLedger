import SwiftUI

@main struct MyApp: App {
    @State private var container = Result { try AppContainer() }

    var body: some Scene {
        WindowGroup {
            switch container {
            case let .success(container):
                ContentView(viewModel: container.authViewModel, overviewRepository: container.overviewRepository,
                            settlementsRepository: container.settlementsRepository, escrowRepository: container.escrowRepository, reportsRepository: container.reportsRepository, statementsRepository: container.statementsRepository)
                    .modifier(LedgerAppearance())
            case let .failure(error):
                ContentUnavailableView(L10n.unableToStart, systemImage: "gearshape",
                                       description: Text(error.localizedDescription))
            }
        }
    }
}
