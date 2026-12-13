import Foundation
import Observation

@MainActor
@Observable
final class AuthViewModel {
    enum State: Equatable {
        case restoring
        case restoreFailed
        case signedOut
        case signedIn(AuthSession)
    }

    var username = ""
    var password = ""
    private(set) var state: State = .restoring
    private(set) var isSigningIn = false
    private(set) var message: String?
    @ObservationIgnored private let repository: any AuthRepositoryProviding
    @ObservationIgnored private var expiryTask: Task<Void, Never>?
    @ObservationIgnored private var isRestoring = false
    @ObservationIgnored private var operation = 0

    init(repository: any AuthRepositoryProviding) {
        self.repository = repository
        repository.onSessionExpired = { [weak self] in self?.sessionExpired() }
    }

    var canSignIn: Bool {
        !isSigningIn && !username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && username.utf16.count <= 64 && !password.isEmpty && password.utf16.count <= 256
    }

    func restoreSession() async {
        guard !isRestoring, state == .restoring || state == .restoreFailed else { return }
        isRestoring = true
        operation += 1
        let currentOperation = operation
        defer { isRestoring = false }
        state = .restoring
        message = nil
        do {
            let session = try await repository.restoreSession()
            guard currentOperation == operation else { return }
            if let session { accept(session) }
            else { state = .signedOut }
        } catch is CancellationError {
            guard currentOperation == operation else { return }
            state = .restoreFailed
        } catch APIError.sessionExpired {
            guard currentOperation == operation else { return }
            sessionExpired()
        } catch {
            guard currentOperation == operation else { return }
            state = .restoreFailed
            message = error.localizedDescription
        }
    }

    func signIn() async {
        guard state == .signedOut, canSignIn else { return }
        isSigningIn = true
        operation += 1
        let currentOperation = operation
        message = nil
        defer {
            isSigningIn = false
            password = ""
        }
        do {
            // Preserve credentials exactly; only emptiness validation trims whitespace.
            let session = try await repository.signIn(username: username, password: password)
            guard currentOperation == operation else { return }
            accept(session)
        } catch is CancellationError {
            return
        } catch {
            guard currentOperation == operation else { return }
            message = error.localizedDescription
        }
    }

    func signOut() {
        operation += 1
        expiryTask?.cancel()
        expiryTask = nil
        state = .signedOut
        password = ""
        message = nil
        do { try repository.signOut() }
        catch { message = error.localizedDescription }
    }

    func checkSessionExpiry() {
        guard case let .signedIn(session) = state, session.expiresAt <= Date() else { return }
        signOut()
        message = APIError.sessionExpired.localizedDescription
    }

    private func accept(_ session: AuthSession) {
        state = .signedIn(session)
        message = nil
        expiryTask?.cancel()
        expiryTask = Task { [weak self] in
            let delay = max(0, session.expiresAt.timeIntervalSinceNow)
            do { try await Task.sleep(for: .seconds(delay)) }
            catch { return }
            self?.checkSessionExpiry()
        }
    }

    private func sessionExpired() {
        operation += 1
        expiryTask?.cancel()
        expiryTask = nil
        state = .signedOut
        password = ""
        message = APIError.sessionExpired.localizedDescription
    }
}
