import Foundation

@MainActor
protocol AuthRepositoryProviding: AnyObject {
    var onSessionExpired: (() -> Void)? { get set }
    func signIn(username: String, password: String) async throws -> AuthSession
    func restoreSession() async throws -> AuthSession?
    func signOut() throws
}

@MainActor
final class AuthRepository: AuthRepositoryProviding {
    var onSessionExpired: (() -> Void)?
    private let apiService: any AuthAPIProviding
    private let credentialStore: any CredentialStoring
    private let now: () -> Date
    private var generation = 0

    init(apiService: any AuthAPIProviding, credentialStore: any CredentialStoring,
         now: @escaping () -> Date = Date.init) {
        self.apiService = apiService
        self.credentialStore = credentialStore
        self.now = now
        apiService.onUnauthorized = { [weak self] in
            guard let self else { return }
            self.generation += 1
            self.apiService.credential = nil
            // A rejected credential must never unlock the UI, even if Keychain is locked.
            try? self.credentialStore.delete()
            self.onSessionExpired?()
        }
    }

    func signIn(username: String, password: String) async throws -> AuthSession {
        generation += 1
        let attempt = generation
        let token = try await apiService.login(LoginRequest(username: username, password: password))
        try checkAttempt(attempt)
        guard token.tokenType.caseInsensitiveCompare("Bearer") == .orderedSame,
              !token.accessToken.isEmpty, token.expiresIn > 0 else { throw APIError.invalidResponse }
        let credential = StoredCredential(accessToken: token.accessToken,
                                          expiresAt: min(token.expiresAtUtc, now().addingTimeInterval(Double(token.expiresIn))))
        guard credential.expiresAt > now() else { throw APIError.sessionExpired }
        let user = try await apiService.currentUser(accessToken: credential.accessToken)
        try checkAttempt(attempt)
        guard credential.expiresAt > now() else { throw APIError.sessionExpired }
        try credentialStore.save(credential)
        apiService.credential = credential
        return AuthSession(user: user, expiresAt: credential.expiresAt)
    }

    func restoreSession() async throws -> AuthSession? {
        generation += 1
        let attempt = generation
        guard let credential = try credentialStore.load() else { return nil }
        guard credential.expiresAt > now() else {
            try signOut()
            throw APIError.sessionExpired
        }
        do {
            let user = try await apiService.currentUser(accessToken: credential.accessToken)
            try checkAttempt(attempt)
            guard credential.expiresAt > now() else {
                throw APIError.sessionExpired
            }
            apiService.credential = credential
            return AuthSession(user: user, expiresAt: credential.expiresAt)
        } catch let error as APIError {
            try checkAttempt(attempt)
            if case .sessionExpired = error {
                try signOut()
                throw error
            }
            if case .rejected(status: 401, problem: _, retryAfter: _) = error {
                try signOut()
                throw APIError.sessionExpired
            }
            // Preserve valid saved credentials on temporary network failures for explicit retry.
            throw error
        }
    }

    func signOut() throws {
        generation += 1
        apiService.credential = nil
        try credentialStore.delete()
    }

    private func checkAttempt(_ attempt: Int) throws {
        try Task.checkCancellation()
        guard attempt == generation else { throw CancellationError() }
    }
}
