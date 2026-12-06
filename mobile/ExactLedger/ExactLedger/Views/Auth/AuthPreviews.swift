#if DEBUG
import SwiftUI

@MainActor
private final class PreviewAuthRepository: AuthRepositoryProviding {
    var onSessionExpired: (() -> Void)?
    let expired: Bool

    init(expired: Bool = false) { self.expired = expired }

    func restoreSession() async throws -> AuthSession? {
        if expired { throw APIError.sessionExpired }
        return nil
    }

    func signIn(username: String, password: String) async throws -> AuthSession {
        try await Task.sleep(for: .seconds(1))
        throw APIError.rejected(status: 401,
                               problem: APIProblem(code: "INVALID_CREDENTIALS", message: nil, title: nil,
                                                   correlationId: nil, errors: nil), retryAfter: nil)
    }

    func signOut() throws {}
}

#Preview("Sign in · Light") {
    ContentView(viewModel: AuthViewModel(repository: PreviewAuthRepository()), overviewRepository: PreviewOverviewRepository(), settlementsRepository: PreviewSettlementsRepository(), escrowRepository: PreviewEscrowRepository(), reportsRepository: PreviewReportsRepository(), statementsRepository: PreviewStatementsRepository())
        .preferredColorScheme(.light)
}

#Preview("Sign in · Dark") {
    ContentView(viewModel: AuthViewModel(repository: PreviewAuthRepository()), overviewRepository: PreviewOverviewRepository(), settlementsRepository: PreviewSettlementsRepository(), escrowRepository: PreviewEscrowRepository(), reportsRepository: PreviewReportsRepository(), statementsRepository: PreviewStatementsRepository())
        .preferredColorScheme(.dark)
}

#Preview("Session expired") {
    ContentView(viewModel: AuthViewModel(repository: PreviewAuthRepository(expired: true)), overviewRepository: PreviewOverviewRepository(), settlementsRepository: PreviewSettlementsRepository(), escrowRepository: PreviewEscrowRepository(), reportsRepository: PreviewReportsRepository(), statementsRepository: PreviewStatementsRepository())
}

#Preview("Accessibility text") {
    ContentView(viewModel: AuthViewModel(repository: PreviewAuthRepository()), overviewRepository: PreviewOverviewRepository(), settlementsRepository: PreviewSettlementsRepository(), escrowRepository: PreviewEscrowRepository(), reportsRepository: PreviewReportsRepository(), statementsRepository: PreviewStatementsRepository())
        .environment(\.dynamicTypeSize, .accessibility3)
}
#endif
