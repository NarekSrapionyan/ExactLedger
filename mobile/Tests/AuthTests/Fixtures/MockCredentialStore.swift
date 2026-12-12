import Foundation
@testable import AuthTestSupport

/// Demo sessions stay in memory and never touch the live Keychain.
@MainActor
final class MockCredentialStore: CredentialStoring {
    private var credential: StoredCredential?
    func load() throws -> StoredCredential? { credential }
    func save(_ credential: StoredCredential) throws { self.credential = credential }
    func delete() throws { credential = nil }
}
