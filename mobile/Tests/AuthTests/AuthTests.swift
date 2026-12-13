import Foundation
import Testing
@testable import AuthTestSupport

@MainActor
private final class MemoryCredentials: CredentialStoring {
    var value: StoredCredential?
    var failSave = false
    func load() throws -> StoredCredential? { value }
    func save(_ credential: StoredCredential) throws {
        if failSave { throw CredentialStoreError(status: -1) }
        value = credential
    }
    func delete() throws { value = nil }
}

@MainActor
private final class StubAuthAPI: AuthAPIProviding {
    var credential: StoredCredential?
    var onUnauthorized: (() -> Void)?
    var loginCount = 0
    var meCount = 0
    var loginRequest: LoginRequest?
    var failure: Error?
    var onMe: (() -> Void)?
    let user = AuthenticatedUser(id: "identity-1", username: "finance", roles: ["FinanceOperator", "ConfigurationAdministrator"],
                                 clientId: nil, partyId: nil)
    var expiry = Date().addingTimeInterval(1800)
    func login(_ request: LoginRequest) async throws -> AccessTokenResponse {
        loginCount += 1
        loginRequest = request
        await Task.yield()
        if let failure { throw failure }
        return AccessTokenResponse(accessToken: "test-token", tokenType: "Bearer", expiresIn: 1800, expiresAtUtc: expiry)
    }
    func currentUser(accessToken: String) async throws -> AuthenticatedUser {
        meCount += 1
        onMe?()
        if let failure { throw failure }
        return user
    }
}

@MainActor
struct AuthTests {
    @Test func tokenExpiringWhileIdentityLoadsIsRemoved() async {
        let api = StubAuthAPI()
        let store = MemoryCredentials()
        var now = Date()
        store.value = StoredCredential(accessToken: "expiring", expiresAt: now.addingTimeInterval(1))
        api.onMe = { now = now.addingTimeInterval(2) }
        let repository = AuthRepository(apiService: api, credentialStore: store, now: { now })
        do {
            _ = try await repository.restoreSession()
            Issue.record("Expected expiry while loading identity")
        } catch APIError.sessionExpired { }
        catch { Issue.record("Unexpected error: \(error)") }
        #expect(store.value == nil)
        #expect(api.credential == nil)
    }

    @Test func failedLoginClearsPasswordAndShowsCredentialError() async {
        let api = StubAuthAPI()
        api.failure = APIError.rejected(status: 401,
                                       problem: APIProblem(code: "INVALID_CREDENTIALS", message: nil, title: nil,
                                                           correlationId: nil, errors: nil), retryAfter: nil)
        let store = MemoryCredentials()
        let model = AuthViewModel(repository: AuthRepository(apiService: api, credentialStore: store))
        await model.restoreSession()
        model.username = "finance"
        model.password = "wrong-password"
        await model.signIn()
        #expect(model.state == .signedOut)
        #expect(model.password.isEmpty)
        #expect(model.message?.contains("username or password") == true)
        #expect(store.value == nil)
    }

    @Test func loginLoadsIdentityBeforeSavingAndPreservesPassword() async throws {
        let api = StubAuthAPI()
        let store = MemoryCredentials()
        api.onMe = { #expect(store.value == nil); #expect(api.credential == nil) }
        let repository = AuthRepository(apiService: api, credentialStore: store)
        let session = try await repository.signIn(username: "finance", password: " password with spaces ")
        #expect(api.loginRequest?.password == " password with spaces ")
        #expect(session.user.roles.count == 2)
        #expect(store.value?.accessToken == "test-token")
        #expect(api.credential?.accessToken == "test-token")
    }

    @Test func persistenceFailureDoesNotAuthenticate() async {
        let api = StubAuthAPI()
        let store = MemoryCredentials()
        store.failSave = true
        let repository = AuthRepository(apiService: api, credentialStore: store)
        do {
            _ = try await repository.signIn(username: "finance", password: "password")
            Issue.record("Expected a storage error")
        } catch { #expect(api.credential == nil) }
    }

    @Test func expiredCredentialIsRemovedWithoutNetworkCall() async {
        let api = StubAuthAPI()
        let store = MemoryCredentials()
        store.value = StoredCredential(accessToken: "expired", expiresAt: .distantPast)
        let repository = AuthRepository(apiService: api, credentialStore: store)
        do {
            _ = try await repository.restoreSession()
            Issue.record("Expected expiry")
        } catch { #expect(error is APIError) }
        #expect(store.value == nil)
        #expect(api.meCount == 0)
    }

    @Test func restoreNetworkFailurePreservesCredentialButDoesNotUnlock() async {
        let api = StubAuthAPI()
        api.failure = APIError.transport
        let store = MemoryCredentials()
        store.value = StoredCredential(accessToken: "saved", expiresAt: .distantFuture)
        let model = AuthViewModel(repository: AuthRepository(apiService: api, credentialStore: store))
        await model.restoreSession()
        #expect(model.state == .restoreFailed)
        #expect(store.value != nil)
        #expect(api.credential == nil)
        api.failure = nil
        await model.restoreSession()
        if case .signedIn = model.state {} else { Issue.record("Retry should authenticate") }
        model.signOut()
    }

    @Test func rejectedSavedTokenReturnsToSignIn() async {
        let api = StubAuthAPI()
        api.failure = APIError.rejected(status: 401, problem: nil, retryAfter: nil)
        let store = MemoryCredentials()
        store.value = StoredCredential(accessToken: "revoked", expiresAt: .distantFuture)
        let model = AuthViewModel(repository: AuthRepository(apiService: api, credentialStore: store))
        await model.restoreSession()
        #expect(model.state == .signedOut)
        #expect(model.message?.contains("expired") == true)
        #expect(store.value == nil)
    }

    @Test func duplicateSubmissionsArePreventedAndPasswordCleared() async {
        let api = StubAuthAPI()
        let store = MemoryCredentials()
        let model = AuthViewModel(repository: AuthRepository(apiService: api, credentialStore: store))
        await model.restoreSession()
        model.username = "finance"
        model.password = "password"
        async let first: Void = model.signIn()
        async let second: Void = model.signIn()
        _ = await (first, second)
        #expect(api.loginCount == 1)
        #expect(model.password.isEmpty)
        #expect(!model.isSigningIn)
        model.signOut()
        #expect(store.value == nil)
        #expect(api.credential == nil)
    }

    @Test func signOutDuringLoginCannotResurrectSession() async {
        let api = StubAuthAPI()
        let store = MemoryCredentials()
        let repository = AuthRepository(apiService: api, credentialStore: store)
        api.onMe = { try? repository.signOut() }
        do {
            _ = try await repository.signIn(username: "finance", password: "password")
            Issue.record("Expected cancellation")
        } catch { #expect(error is CancellationError) }
        #expect(store.value == nil)
        #expect(api.credential == nil)
    }

    @Test func unauthorizedResponseLocksActiveSession() async throws {
        let api = StubAuthAPI()
        let store = MemoryCredentials()
        let model = AuthViewModel(repository: AuthRepository(apiService: api, credentialStore: store))
        await model.restoreSession()
        model.username = "finance"
        model.password = "password"
        await model.signIn()
        api.onUnauthorized?()
        #expect(model.state == .signedOut)
        #expect(store.value == nil)
        #expect(api.credential == nil)
    }

    @Test func credentialValidationMatchesServerLengths() async {
        let model = AuthViewModel(repository: AuthRepository(apiService: StubAuthAPI(), credentialStore: MemoryCredentials()))
        await model.restoreSession()
        model.username = "   "
        model.password = "password"
        #expect(!model.canSignIn)
        model.username = String(repeating: "a", count: 65)
        #expect(!model.canSignIn)
        model.username = "finance"
        model.password = String(repeating: "a", count: 257)
        #expect(!model.canSignIn)
        model.password = " password "
        #expect(model.canSignIn)
    }

    @Test func backendTimestampFormatsDecode() throws {
        for timestamp in ["2026-11-29T17:00:00Z", "2026-11-29T17:00:00.1234567+00:00"] {
            let data = Data("{\"accessToken\":\"token\",\"tokenType\":\"Bearer\",\"expiresIn\":1800,\"expiresAtUtc\":\"\(timestamp)\"}".utf8)
            let response = try APIService.decoder().decode(AccessTokenResponse.self, from: data)
            #expect(response.expiresIn == 1800)
        }
    }

    @Test func configurationRejectsPlaintextAndEmbeddedSecrets() throws {
        for address in ["http://localhost:5243", "https://user:password@example.com", "https://example.com?token=secret"] {
            #expect(throws: APIError.self) { try APIConfiguration(baseURL: URL(string: address)!) }
        }
        _ = try APIConfiguration(baseURL: URL(string: "https://example.com")!)
    }
}
