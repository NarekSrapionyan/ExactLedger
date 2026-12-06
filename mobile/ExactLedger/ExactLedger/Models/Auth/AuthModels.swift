import Foundation

struct LoginRequest: Encodable, Sendable {
    let username: String
    let password: String
}

struct AccessTokenResponse: Codable, Sendable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
    let expiresAtUtc: Date
}

struct AuthenticatedUser: Codable, Equatable, Sendable {
    let id: String
    let username: String
    let roles: [String]
    let clientId: String?
    let partyId: UUID?
}

struct AuthSession: Equatable, Sendable {
    let user: AuthenticatedUser
    let expiresAt: Date
}

/// Only this credential is persisted; passwords and user profiles are never saved.
struct StoredCredential: Codable, Sendable {
    let accessToken: String
    let expiresAt: Date
}
