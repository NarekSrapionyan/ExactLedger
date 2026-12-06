import Foundation

enum AppDataSource { case mock, live }

@MainActor
final class AppContainer {
    let authViewModel: AuthViewModel
    let overviewRepository: OverviewRepository
    let settlementsRepository: SettlementsRepository
    let escrowRepository: EscrowRepository
    let reportsRepository: ReportsRepository
    let statementsRepository: StatementsRepository
    let usesMockData: Bool

    init(dataSource: AppDataSource = .mock, mockScenario: MockScenario = .populated) throws {
        usesMockData = dataSource == .mock
        switch dataSource {
        case .mock:
            let apiService = MockAPIService(scenario: mockScenario)
            overviewRepository = OverviewRepository(apiService: apiService)
            settlementsRepository = SettlementsRepository(apiService: apiService)
            escrowRepository = EscrowRepository(apiService: apiService)
            reportsRepository = ReportsRepository(apiService: apiService)
            statementsRepository = StatementsRepository(apiService: apiService)
            authViewModel = AuthViewModel(repository: AuthRepository(apiService: apiService, credentialStore: MockCredentialStore()))
            authViewModel.username = "finance"
            authViewModel.password = "demo"
        case .live:
            let configuration = try APIConfiguration.current()
            let apiService = APIService(configuration: configuration)
            overviewRepository = OverviewRepository(apiService: apiService)
            settlementsRepository = SettlementsRepository(apiService: apiService)
            escrowRepository = EscrowRepository(apiService: apiService)
            reportsRepository = ReportsRepository(apiService: apiService)
            statementsRepository = StatementsRepository(apiService: apiService)
            let service = (Bundle.main.bundleIdentifier ?? "ExactLedger") + ".auth." + configuration.baseURL.absoluteString
            let store = KeychainCredentialStore(service: service)
            authViewModel = AuthViewModel(repository: AuthRepository(apiService: apiService, credentialStore: store))
        }
    }
}
