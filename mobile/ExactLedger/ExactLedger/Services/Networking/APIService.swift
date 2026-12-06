import Alamofire
import Foundation

@MainActor
final class APIService {
    private let configuration: APIConfiguration
    private let session: Session
    var credential: StoredCredential?
    var onUnauthorized: (() -> Void)?

    init(configuration: APIConfiguration, session: Session? = nil) {
        self.configuration = configuration
        let settings = URLSessionConfiguration.ephemeral
        settings.urlCache = nil
        settings.httpCookieStorage = nil
        settings.timeoutIntervalForRequest = 30
        settings.timeoutIntervalForResource = 60
        self.session = session ?? Session(configuration: settings, redirectHandler: Redirector(behavior: .doNotFollow))
    }

    /// Shared transport. Feature extensions describe endpoints; repositories own workflows.
    func request<Response: Decodable>(
        _ path: String, method: HTTPMethod = .get, body: Data? = nil,
        authenticated: Bool = true, accessToken: String? = nil, queryItems: [URLQueryItem] = []
    ) async throws -> Response {
        var token = accessToken
        if authenticated && token == nil {
            guard let credential, credential.expiresAt > Date() else {
                onUnauthorized?()
                throw APIError.sessionExpired
            }
            token = credential.accessToken
        }
        guard var components = URLComponents(url: configuration.baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false) else {
            throw APIError.configuration
        }
        if !queryItems.isEmpty { components.queryItems = queryItems }
        guard let url = components.url else { throw APIError.configuration }
        var request = URLRequest(url: url)
        request.httpMethod = method.rawValue
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if body != nil { request.setValue("application/json", forHTTPHeaderField: "Content-Type") }
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }

        let response = await session.request(request).serializingData().response
        if Task.isCancelled || response.error?.isExplicitlyCancelledError == true { throw CancellationError() }
        guard let http = response.response else { throw APIError.transport }
        guard (200..<300).contains(http.statusCode) else {
            if http.statusCode == 401, authenticated, token == credential?.accessToken {
                onUnauthorized?()
            }
            let problem = response.data.flatMap { try? Self.decoder().decode(APIProblem.self, from: $0) }
            throw APIError.rejected(status: http.statusCode, problem: problem,
                                    retryAfter: http.value(forHTTPHeaderField: "Retry-After"))
        }
        guard response.error == nil, let data = response.data else { throw APIError.transport }
        do { return try Self.decoder().decode(Response.self, from: data) }
        catch { throw APIError.invalidResponse }
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        // ASP.NET emits timestamps both with and without fractional seconds.
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let value = try container.decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: value) { return date }
            formatter.formatOptions = [.withInternetDateTime]
            if let date = formatter.date(from: value) { return date }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Invalid UTC timestamp")
        }
        return decoder
    }
}
