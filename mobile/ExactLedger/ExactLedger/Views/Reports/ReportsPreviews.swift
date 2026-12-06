#if DEBUG
import SwiftUI

@MainActor
struct PreviewReportsRepository: ReportsRepositoryProviding {
    var empty = false
    var fails = false
    func load(kind: ReportKind, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportPage {
        if fails { throw APIError.transport }
        let api = MockAPIService(scenario: empty ? .empty : .populated, latency: .zero)
        let auth = AuthRepository(apiService: api, credentialStore: MockCredentialStore())
        _ = try await auth.signIn(username: "finance", password: "demo")
        return try await ReportsRepository(apiService: api).load(kind: kind, currency: currency, offset: offset, limit: limit)
    }
}

#Preview("Reports") { ReportsView(repository: PreviewReportsRepository()) }
#Preview("Reports · Dark") { ReportsView(repository: PreviewReportsRepository()).preferredColorScheme(.dark) }
#Preview("Reports · Empty") { ReportsView(repository: PreviewReportsRepository(empty: true)) }
#Preview("Reports · Error") { ReportsView(repository: PreviewReportsRepository(fails: true)) }
#Preview("Reports · Large text") { ReportsView(repository: PreviewReportsRepository()).environment(\.dynamicTypeSize, .accessibility3) }
#endif
