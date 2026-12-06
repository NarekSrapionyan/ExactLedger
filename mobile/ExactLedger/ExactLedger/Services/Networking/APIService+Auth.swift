import Alamofire
import Foundation

@MainActor
protocol AuthAPIProviding: AnyObject {
    var credential: StoredCredential? { get set }
    var onUnauthorized: (() -> Void)? { get set }
    func login(_ request: LoginRequest) async throws -> AccessTokenResponse
    func currentUser(accessToken: String) async throws -> AuthenticatedUser
}

extension APIService: AuthAPIProviding {
    func login(_ login: LoginRequest) async throws -> AccessTokenResponse {
        try await request("v1/auth/login", method: .post,
                          body: JSONEncoder().encode(login), authenticated: false)
    }

    func currentUser(accessToken: String) async throws -> AuthenticatedUser {
        try await request("v1/auth/me", accessToken: accessToken)
    }
}
