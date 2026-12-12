import Alamofire
import Foundation
import Testing
@testable import AuthTestSupport

private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    static let lock = NSLock()
    static var responseHeaders = ["Content-Type": "application/json"]
    static var handler: ((URLRequest) throws -> (Int, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        Self.lock.lock()
        let handler = Self.handler
        let headers = Self.responseHeaders
        Self.lock.unlock()
        do {
            guard let handler else { throw URLError(.badServerResponse) }
            let (status, data) = try handler(request)
            let response = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: "HTTP/1.1",
                                           headerFields: headers )!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch { client?.urlProtocol(self, didFailWithError: error) }
    }
    override func stopLoading() {}
}

private func configurationRequestBody(_ request: URLRequest) -> Data {
    if let body = request.httpBody { return body }
    guard let stream = request.httpBodyStream else { return Data() }
    stream.open()
    defer { stream.close() }
    var body = Data(), buffer = [UInt8](repeating: 0, count: 4096)
    while stream.hasBytesAvailable {
        let count = stream.read(&buffer, maxLength: buffer.count)
        if count <= 0 { break }
        body.append(contentsOf: buffer.prefix(count))
    }
    return body
}

@Suite(.serialized)
@MainActor
struct APIServiceTests {
    @Test func clearingTransportUsesCSVBytesAndAuthenticatedDownloadRoutes() async throws {
        let id = ClearingFixture.id
        for synthetic in [false, true] {
            let bytes = synthetic ? ClearingFixture.statement : ClearingFixture.payout
            let hash = ClearingFixture.hash(bytes)
            let api = try service(headers: ["Content-Type": "text/csv; charset=utf-8", "X-Content-SHA256": hash]) { request in
                #expect(request.httpMethod == (synthetic ? "POST" : "GET"))
                #expect(request.url?.path == "/v1/clearing-batches/" + id.uuidString + (synthetic ? "/simulate-statement" : "/export"))
                #expect(request.value(forHTTPHeaderField: "Accept") == "text/csv")
                #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
                #expect(request.httpBody == nil && request.httpBodyStream == nil)
                return (200, bytes)
            }
            api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
            let response = try await (synthetic ? api.simulateStatement(id: id) : api.downloadPayout(id: id))
            #expect(response.data == bytes && response.sha256 == hash)
        }
        let api = try service { request in
            #expect(request.url?.path == "/v1/clearing-batches/" + id.uuidString + "/confirm-simulated")
            #expect(request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
            #expect(request.value(forHTTPHeaderField: "Content-Type") == "text/csv; charset=utf-8")
            #expect(configurationRequestBody(request) == ClearingFixture.statement)
            return (200, try ClearingFixture.data(.confirmed))
        }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        #expect(try await api.confirmClearing(id: id, statement: ClearingFixture.statement).state == .confirmed)
    }

    @Test func clearingPreparationHandlesEmpty204WithoutInventingABatch() async throws {
        let api = try service { request in
            #expect(request.httpMethod == "POST" && request.url?.path == "/v1/clearing-batches")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
            let body = try JSONDecoder().decode(PrepareClearingRequest.self, from: configurationRequestBody(request))
            #expect(body.businessDate == "2026-12-12" && body.currency == .kwd)
            return (204, Data())
        }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        #expect(try await api.prepareClearing(PrepareClearingRequest(businessDate: "2026-12-12", currency: .kwd)) == nil)
    }

    @Test func clearingPreparationReportsNewAndExistingBatches() async throws {
        for status in [201, 200] {
            let api = try service { _ in (status, try ClearingFixture.data(.prepared)) }
            api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
            let prepared = try #require(try await api.prepareClearing(PrepareClearingRequest(businessDate: "2026-12-12", currency: .usd)))
            #expect(prepared.created == (status == 201) && prepared.batch.id == ClearingFixture.id)
        }
    }

    @Test func reportExportSendsStableKeyAndDownloadsSameOriginArtifact() async throws {
        let id = ClearingFixture.id, key = UUID().uuidString
        let api = try service { request in
            #expect(request.httpMethod == "POST" && request.url?.path == "/v1/reports/trial-balance/exports")
            #expect(request.value(forHTTPHeaderField: "Idempotency-Key") == key)
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
            let body = try JSONDecoder().decode(ReportFilter.self, from: configurationRequestBody(request))
            #expect(body.currency == "KWD" && body.cutSequence == 42)
            let json: [String: Any] = ["id": id.uuidString, "kind": "trial-balance", "generatedAtUtc": "2026-12-12T00:00:00Z", "sha256": ClearingFixture.hash(ClearingFixture.payout), "recordCount": 1, "totals": [], "downloadUrl": "https://untrusted.example/ignore"]
            return (201, try JSONSerialization.data(withJSONObject: json))
        }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        let filter = ReportFilter(currency: "KWD", partyId: nil, from: nil, to: nil, cutSequence: 42, batchId: nil)
        for _ in 0..<2 { #expect(try await api.createReportExport(kind: .trialBalance, filter: filter, key: key).id == id) }
        let hash = ClearingFixture.hash(ClearingFixture.payout)
        let download = try service(headers: ["Content-Type": "text/csv", "ETag": "\"" + hash + "\""]) { request in
            #expect(request.httpMethod == "GET" && request.url?.host == "api.example.test")
            #expect(request.url?.path == "/v1/reports/exports/" + id.uuidString + "/download")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
            #expect(request.value(forHTTPHeaderField: "Accept") == "text/csv")
            return (200, ClearingFixture.payout)
        }
        download.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        #expect(try await download.downloadReportExport(id: id).sha256 == hash)
    }

    @Test func csvUnauthorizedResponseInvalidatesSessionAndPreservesProblemDetails() async throws {
        let api = try service { _ in (401, Data(#"{"code":"UNAUTHENTICATED"}"#.utf8)) }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        var invalidations = 0
        api.onUnauthorized = { invalidations += 1 }
        await #expect(throws: APIError.self) { try await api.downloadPayout(id: ClearingFixture.id) }
        #expect(invalidations == 1)
        let mismatch = try service { _ in (409, Data(#"{"code":"STATEMENT_MISMATCH","details":[{"code":"AmountMismatch","subject":null,"line":2}]}"#.utf8)) }
        mismatch.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        do {
            _ = try await mismatch.confirmClearing(id: ClearingFixture.id, statement: ClearingFixture.statement)
            Issue.record("Expected mismatch")
        } catch APIError.rejected(let status, let problem, _) {
            #expect(status == 409 && problem?.details?.first?.line == 2)
        }
    }

    @Test func configurationWritesUseAuthenticatedContractsAndAcceptNoContent() async throws {
        let id = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
        for kind in ConfigurationKind.allCases {
            let draft = try ConfigurationTests().draft(kind)
            let encoder = JSONEncoder(); encoder.dateEncodingStrategy = .iso8601
            let response: Data
            if kind == .rule {
                response = try encoder.encode(StoredRuleVersion(id: id, content: draft.ruleContent(), publishedBy: nil, publishedAtUtc: nil))
            } else {
                response = try encoder.encode(StoredProfileVersion(id: id, content: draft.profileContent(), publishedBy: nil, publishedAtUtc: nil))
            }
            for update in [false, true] {
                let api = try service { request in
                    #expect(request.httpMethod == (update ? "PUT" : "POST"))
                    #expect(request.url?.path == "/" + kind.path + (update ? "/" + id.uuidString : ""))
                    #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
                    #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
                    let body = configurationRequestBody(request)
                    let object = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
                    #expect(object["publishedBy"] == nil && object["publishedAtUtc"] == nil)
                    #expect(object["version"] as? Int == 1)
                    #expect((object["effectiveFrom"] as? String)?.hasSuffix("Z") == true)
                    let fixtures = try #require(object["fixtures"] as? [[String: Any]])
                    let gross = try #require(fixtures.first?["gross"] as? [String: Any])
                    #expect(gross["amount"] as? String == "100.00")
                    #expect(gross["currency"] as? String == "USD")
                    return (200, response)
                }
                api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
                if kind == .rule { _ = try await api.saveRule(draft.ruleContent(), id: update ? id : nil) }
                else { _ = try await api.saveProfile(draft.profileContent(), id: update ? id : nil) }
            }
            for publish in [false, true] {
                let api = try service { request in
                    #expect(request.httpMethod == "POST")
                    #expect(request.url?.path == "/" + kind.path + "/" + id.uuidString + (publish ? "/publish" : "/validate"))
                    #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
                    #expect(request.httpBody == nil)
                    return publish ? (204, Data()) : (200, Data(#"{"passed":true}"#.utf8))
                }
                api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
                if publish { try await api.publishConfiguration(kind, id: id) }
                else { #expect(try await api.validateConfiguration(kind, id: id).passed) }
            }
        }
    }

    @Test func participantRegistrationAndAccountPaginationUseBackendContracts() async throws {
        let id = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
        let api = try service { request in
            #expect(request.url?.path == "/v1/parties" && request.httpMethod == "POST")
            #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
            let body = configurationRequestBody(request)
            let object = try #require(JSONSerialization.jsonObject(with: body) as? [String: Any])
            #expect(object["id"] as? String == id.uuidString)
            #expect(object["payoutEligible"] as? Bool == false)
            return (201, Data(#"{"id":"10000000-0000-0000-0000-000000000001","name":"Synthetic","status":"Active","payoutEligible":false}"#.utf8))
        }
        api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
        #expect(try await api.registerParticipant(RegisterParticipant(id: id, name: "Synthetic", payoutEligible: false)).id == id)
        for accounts in [true, false] {
            let reader = try service { request in
                #expect(request.httpMethod == "GET")
                #expect(request.url?.path == (accounts ? "/v1/accounts" : "/v1/parties"))
                #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
                let query = URLComponents(url: request.url!, resolvingAgainstBaseURL: false)!.queryItems!
                #expect(query.contains(URLQueryItem(name: "offset", value: "100")))
                #expect(query.contains(URLQueryItem(name: "limit", value: "100")))
                return (200, Data("[]".utf8))
            }
            reader.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
            if accounts { _ = try await reader.configurationAccounts(offset: 100) }
            else { _ = try await reader.configurationParticipants(offset: 100) }
        }
    }

    @Test func settlementDetailAndTraceUseAuthorizedReadEndpoints() async throws {
        for own in [false, true] {
            let api = try service { request in
                #expect(request.httpMethod == "GET")
                #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer active")
                #expect(request.url?.query == nil)
                let base = "/v1/settlements/10000000-0000-0000-0000-000000000001"
                #expect(request.url?.path == base || request.url?.path == base + "/trace")
                return (200, own ? SettlementDetailFixture.own : SettlementDetailFixture.full)
            }
            api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
            let detail = try await api.settlementDetail(id: SettlementDetailFixture.id)
            let trace = try await api.settlementTrace(id: SettlementDetailFixture.id)
            #expect(detail.id == SettlementDetailFixture.id && trace.id == detail.id)
            if own {
                guard case .own = detail, case .own = trace else { Issue.record("Expected restricted response"); continue }
            } else {
                guard case .full = detail, case .full = trace else { Issue.record("Expected full response"); continue }
            }
        }
    }

    @Test func deniedSettlementDetailAndTraceSurfaceStatusAndOnlyUnauthorizedLocksSession() async throws {
        for status in [401, 403, 404] {
            for trace in [false, true] {
                let api = try service { request in
                    #expect(request.url?.path == "/v1/settlements/10000000-0000-0000-0000-000000000001" + (trace ? "/trace" : ""))
                    return (status, Data(#"{"code":"DENIED"}"#.utf8))
                }
                api.credential = StoredCredential(accessToken: "active", expiresAt: .distantFuture)
                var invalidations = 0
                api.onUnauthorized = { invalidations += 1 }
                do {
                    _ = trace ? try await api.settlementTrace(id: SettlementDetailFixture.id)
                              : try await api.settlementDetail(id: SettlementDetailFixture.id)
                    Issue.record("Expected \(status) rejection")
                } catch APIError.rejected(let received, _, _) {
                    #expect(received == status)
                }
                #expect(invalidations == (status == 401 ? 1 : 0))
            }
        }
    }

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

    private func service(headers: [String: String] = ["Content-Type": "application/json"], handler: @escaping (URLRequest) throws -> (Int, Data)) throws -> APIService {
        StubURLProtocol.lock.lock()
        StubURLProtocol.handler = handler
        StubURLProtocol.responseHeaders = headers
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
