import Alamofire
import Foundation
import Testing
@testable import AuthTestSupport

private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    static let lock = NSLock()
    static var handler: ((URLRequest) throws -> (Int, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.lock.lock()
        let handler = Self.handler
        Self.lock.unlock()
        do {
            guard let handler else { throw URLError(.badServerResponse) }
            let (status, data) = try handler(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1",
                                           headerFields: ["Content-Type": "application/json"] )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch { client?.urlProtocol(self, didFailWithError: error) }
    }
    override func stopLoading() {}
}

@Suite(.serialized)
@MainActor
struct APIServiceTests {
    @Test func statementUsesAuthenticatedPayeeRouteAndCurrencyPagination() async throws {
        let party = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
        let api = try service { request in
            #expect(request.httpMethod == "GET")
            #expect(request.url?.path == "/v1/payees/10000000-0000-0000-0000-000000000001/statement")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!.queryItems!
            #expect(query.contains(URLQueryItem(name: "currency", value: "JPY")))
            #expect(query.contains(URLQueryItem(name: "offset", value: "20")))
            #expect(query.contains(URLQueryItem(name: "limit", value: "20")))
            #expect(!query.contains { $0.name == "from" || $0.name == "to" })
            return (200, Data(#"{"kind":"payee-statement","filter":{"currency":"JPY","partyId":"10000000-0000-0000-0000-000000000001"},"columns":[],"rows":[],"recordCount":20,"offset":20,"limit":20,"totals":[]}"#.utf8))
        }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        let response = try await api.statement(partyId: party, currency: .jpy, offset: 20, limit: 20)
        #expect(response.filter.partyId == party)
    }

    @Test func escrowUsesBareArrayAndAuthenticatedBodylessRelease() async throws {
        let id = UUID(uuidString: "40000000-0000-0000-0000-000000000001")!
        let api = try service { request in
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
            if request.httpMethod == "GET" {
                #expect(request.url?.path == "/v1/escrow")
                let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!.queryItems!
                #expect(query.contains(URLQueryItem(name: "currency", value: "KWD")))
                #expect(query.contains(URLQueryItem(name: "offset", value: "20")))
                #expect(query.contains(URLQueryItem(name: "limit", value: "20")))
                return (200, Data("[]".utf8))
            }
            #expect(request.httpMethod == "POST")
            #expect(request.url?.path == "/v1/escrow/holds/40000000-0000-0000-0000-000000000001/release")
            #expect(request.httpBody == nil && request.httpBodyStream == nil)
            return (200, Data(#"{"holdId":"40000000-0000-0000-0000-000000000001","settlementId":"20000000-0000-0000-0000-000000000001","partyId":"10000000-0000-0000-0000-000000000001","journalEntryId":"50000000-0000-0000-0000-000000000001","amount":{"amount":"1.025","currency":"KWD"},"releasedAtUtc":"2026-11-30T08:00:00Z"}"#.utf8))
        }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        #expect(try await api.escrowHolds(currency: .kwd, offset: 20, limit: 20).isEmpty)
        let receipt = try await api.releaseEscrow(id: id)
        #expect(receipt.holdId == id)
        #expect(receipt.amount.amount == "1.025")
    }

    @Test func allCurrenciesOmitsCurrencyQueryAndPreservesPagination() async throws {
        let api = try service { request in
            #expect(request.url?.path == "/v1/settlements")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!.queryItems!
            #expect(!query.contains { $0.name == "currency" })
            #expect(query.contains(URLQueryItem(name: "offset", value: "20")))
            #expect(query.contains(URLQueryItem(name: "limit", value: "20")))
            return (200, Data(#"{"items":[],"offset":20,"limit":20,"hasMore":false}"#.utf8))
        }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        _ = try await api.settlements(currency: nil, offset: 20, limit: 20)
    }

    @Test func reportsAndSettlementsUseExistingAuthenticatedEndpoints() async throws {
        let api = try service { request in
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
            let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!.queryItems!
            #expect(query.contains(URLQueryItem(name: "currency", value: "USD")))
            if request.url?.path == "/v1/reports/account-balances" {
                #expect(query.contains(URLQueryItem(name: "offset", value: "1000")))
                #expect(query.contains(URLQueryItem(name: "limit", value: "1000")))
                return (200, Data(#"{"kind":"account-balances","filter":{"currency":"USD","partyId":null,"from":null,"to":null,"cutSequence":null,"batchId":null},"columns":[],"rows":[],"recordCount":1000,"offset":1000,"limit":1000,"totals":[]}"#.utf8))
            }
            if request.url?.path == "/v1/reports/payout-instructions" {
                #expect(query.contains(URLQueryItem(name: "limit", value: "1")))
                #expect(!query.contains { $0.name == "from" || $0.name == "to" })
                return (200, Data(#"{"kind":"payout-instructions","filter":{"currency":"USD"},"columns":[],"rows":[],"recordCount":0,"offset":0,"limit":1,"totals":[]}"#.utf8))
            }
            #expect(request.url?.path == "/v1/settlements")
            #expect(query.contains(URLQueryItem(name: "limit", value: "5")))
            return (200, Data(#"{"items":[],"offset":0,"limit":5,"hasMore":false}"#.utf8))
        }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        _ = try await api.report(.accountBalances, currency: .usd, offset: 1000, limit: 1000)
        _ = try await api.report(.payoutInstructions, currency: .usd, offset: 0, limit: 1)
        _ = try await api.settlements(currency: .usd, offset: 0, limit: 5)
    }

    private func service(handler: @escaping (URLRequest) throws -> (Int, Data)) throws -> APIService {
        StubURLProtocol.lock.lock()
        StubURLProtocol.handler = handler
        StubURLProtocol.lock.unlock()
        let settings = URLSessionConfiguration.ephemeral
        settings.protocolClasses = [StubURLProtocol.self]
        return APIService(configuration: try APIConfiguration(baseURL: URL(string: "https://api.example.test")!),
                          session: Session(configuration: settings))
    }

    @Test func loginHasJSONBodyAndNoBearerHeader() async throws {
        let api = try service { request in
            #expect(request.url?.path == "/v1/auth/login")
            #expect(request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
            #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
            var body = request.httpBody ?? Data()
            if let stream = request.httpBodyStream {
                stream.open()
                defer { stream.close() }
                var buffer = [UInt8](repeating: 0, count: 4096)
                while stream.hasBytesAvailable {
                    let count = stream.read(&buffer, maxLength: buffer.count)
                    if count <= 0 { break }
                    body.append(contentsOf: buffer.prefix(count))
                }
            }
            let json = try JSONSerialization.jsonObject(with: body) as? [String: String]
            #expect(json?["username"] == "finance")
            #expect(json?["password"] == " unmodified ")
            return (200, Data(#"{"accessToken":"token","tokenType":"Bearer","expiresIn":1800,"expiresAtUtc":"2026-11-29T17:00:00.1234567Z"}"#.utf8))
        }
        api.credential = StoredCredential(accessToken: "old-token", expiresAt: .distantFuture)
        let response = try await api.login(LoginRequest(username: "finance", password: " unmodified "))
        #expect(response.accessToken == "token")
    }

    @Test func meSendsBearerAndDecodesRoleBindings() async throws {
        let api = try service { request in
            #expect(request.url?.path == "/v1/auth/me")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer new-token")
            return (200, Data(#"{"id":"user-1","username":"payee","roles":["Payee"],"clientId":null,"partyId":"10000000-0000-0000-0000-000000000001"}"#.utf8))
        }
        let user = try await api.currentUser(accessToken: "new-token")
        #expect(user.roles == ["Payee"])
        #expect(user.partyId != nil)
    }

    @Test func invalidCredentialsDoNotTriggerSessionInvalidation() async throws {
        let api = try service { _ in
            (401, Data(#"{"code":"INVALID_CREDENTIALS","message":"Authentication is required.","correlationId":"test-id"}"#.utf8))
        }
        var invalidated = false
        api.onUnauthorized = { invalidated = true }
        do {
            _ = try await api.login(LoginRequest(username: "finance", password: "invalid"))
            Issue.record("Expected credential rejection")
        } catch let APIError.rejected(status, problem, _) {
            #expect(status == 401)
            #expect(problem?.code == "INVALID_CREDENTIALS")
            #expect(problem?.correlationId == "test-id")
        }
        #expect(!invalidated)
    }

    @Test func unauthorizedActiveTokenInvalidatesSessionButStaleTokenDoesNot() async throws {
        let api = try service { _ in (401, Data()) }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        var invalidationCount = 0
        api.onUnauthorized = { invalidationCount += 1 }
        _ = try? await api.currentUser(accessToken: "stale")
        #expect(invalidationCount == 0)
        _ = try? await api.currentUser(accessToken: "active")
        #expect(invalidationCount == 1)
    }

    @Test func malformedSuccessDoesNotAuthenticate() async throws {
        let api = try service { _ in (200, Data("{}".utf8)) }
        do {
            _ = try await api.currentUser(accessToken: "token")
            Issue.record("Expected invalid response")
        } catch APIError.invalidResponse { }
    }

    @Test func bodylessRateLimitStillHasUsefulError() async throws {
        let api = try service { _ in (429, Data()) }
        do {
            _ = try await api.login(LoginRequest(username: "finance", password: "password"))
            Issue.record("Expected rate limit")
        } catch let error as APIError {
            #expect(error.localizedDescription.contains("Too many"))
        }
    }
}
