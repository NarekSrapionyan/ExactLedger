#if DEBUG
import SwiftUI

@MainActor struct PreviewStatementsRepository: StatementsRepositoryProviding {
    static let user = AuthenticatedUser(id: "preview-payee", username: "payee", roles: ["Payee"], clientId: nil,
                                        partyId: UUID(uuidString: "10000000-0000-0000-0000-000000000001")!)
    var empty = false
    var fails = false
    func load(partyId: UUID, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> StatementPage {
        if fails { throw APIError.transport }
        let api = MockAPIService(scenario: empty ? .empty : .populated, latency: .zero)
        _ = try await AuthRepository(apiService: api, credentialStore: MockCredentialStore()).signIn(username: "finance", password: "demo")
        return try await StatementsRepository(apiService: api).load(partyId: partyId, currency: currency, offset: offset, limit: limit)
    }
}
#Preview("Statements") {
    StatementsView(user: PreviewStatementsRepository.user, repository: PreviewStatementsRepository())
}
#Preview("Statements · Dark") {
    StatementsView(user: PreviewStatementsRepository.user, repository: PreviewStatementsRepository()).preferredColorScheme(.dark)
}
#Preview("Statements · Empty") {
    StatementsView(user: PreviewStatementsRepository.user, repository: PreviewStatementsRepository(empty: true))
}
#Preview("Statements · Error") {
    StatementsView(user: PreviewStatementsRepository.user, repository: PreviewStatementsRepository(fails: true))
}
#endif
