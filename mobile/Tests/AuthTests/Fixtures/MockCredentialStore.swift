import Foundation
@testable import AuthTestSupport

@MainActor
final class MockCredentialStore: CredentialStoring {
    private var credential: StoredCredential?
    func load() throws -> StoredCredential? { credential }
    func save(_ credential: StoredCredential) throws { self.credential = credential }
    func delete() throws { credential = nil }
}
