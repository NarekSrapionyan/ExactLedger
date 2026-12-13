import Foundation

@MainActor
final class AppContainer {
    let configurationRepository: ConfigurationRepository
    let clearingRepository: ClearingRepository
    let reportExportRepository: ReportExportRepository
    let authViewModel: AuthViewModel
    let overviewRepository: OverviewRepository
    let settlementsRepository: SettlementsRepository
    let settlementDetailRepository: SettlementDetailRepository
    let escrowRepository: EscrowRepository
    let reportsRepository: ReportsRepository
    let statementsRepository: StatementsRepository

    init(configuration: APIConfiguration? = nil) throws {
        let configuration = try configuration ?? APIConfiguration.current()
        let apiService = APIService(configuration: configuration)
        configurationRepository = ConfigurationRepository(apiService: apiService)
        clearingRepository = ClearingRepository(apiService: apiService)
        reportExportRepository = ReportExportRepository(apiService: apiService, serverScope: configuration.baseURL.absoluteString)
        overviewRepository = OverviewRepository(apiService: apiService)
        settlementsRepository = SettlementsRepository(apiService: apiService)
        settlementDetailRepository = SettlementDetailRepository(apiService: apiService)
        escrowRepository = EscrowRepository(apiService: apiService)
        reportsRepository = ReportsRepository(apiService: apiService)
        statementsRepository = StatementsRepository(apiService: apiService)
        let service = (Bundle.main.bundleIdentifier ?? "ExactLedger") + ".auth." + configuration.baseURL.absoluteString
        let store = KeychainCredentialStore(service: service)
        authViewModel = AuthViewModel(repository: AuthRepository(apiService: apiService, credentialStore: store))
    }
}
