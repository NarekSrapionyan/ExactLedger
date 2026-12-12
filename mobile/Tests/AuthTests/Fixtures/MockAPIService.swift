import Foundation
@testable import AuthTestSupport

enum MockScenario {
    case populated, empty, overviewErrorOnce, settlementsErrorOnce, settlementsPageErrorOnce, escrowErrorOnce, escrowReleaseErrorOnce, reportsErrorOnce, statementsErrorOnce
}

/// Local implementation of the same API contracts. Real repositories still map/paginate the DTOs.
@MainActor
final class MockAPIService: AuthAPIProviding, ReportsAPIProviding, SettlementsAPIProviding {
    var escrowReceipts: [UUID: EscrowRelease] = [:]
    var hasFailedEscrow = false
    var hasFailedEscrowRelease = false
    var hasFailedStatements = false
    var credential: StoredCredential?
    var onUnauthorized: (() -> Void)?
    let scenario: MockScenario
    private let latency: Duration
    let now: () -> Date
    private let lifetime: TimeInterval
    let fixtureDate: Date
    private var hasFailedSettlements = false
    private var tokens: [String: (user: AuthenticatedUser, expires: Date)] = [:]
    private var hasFailedReports = false
    private var hasFailedOverview = false
    let sellerID = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
    let partnerID = UUID(uuidString: "10000000-0000-0000-0000-000000000002")!

    init(scenario: MockScenario = .populated, latency: Duration = .milliseconds(300),
         lifetime: TimeInterval = 1800, now: @escaping () -> Date = Date.init) {
        self.scenario = scenario
        self.latency = latency
        self.lifetime = lifetime
        self.now = now
        self.fixtureDate = now()
    }

    func login(_ request: LoginRequest) async throws -> AccessTokenResponse {
        try await delay()
        let roles: [String]
        switch request.username {
        case "finance": roles = ["FinanceOperator"]
        case "payee": roles = ["Payee"]
        case "auditor": roles = ["Auditor"]
        case "admin": roles = ["ConfigurationAdministrator"]
        case "integrator": roles = ["Integrator"]
        case "demo-admin": roles = ["ConfigurationAdministrator", "FinanceOperator"]
        default: throw invalidCredentials
        }
        guard request.password == "demo" else { throw invalidCredentials }
        let user = AuthenticatedUser(id: "mock-\(request.username)", username: request.username, roles: roles,
                                     clientId: roles.contains("Integrator") ? "demo-client" : nil,
                                     partyId: roles.contains("Payee") ? sellerID : nil)
        let token = "mock-" + UUID().uuidString
        let expiry = now().addingTimeInterval(lifetime)
        tokens[token] = (user, expiry)
        return AccessTokenResponse(accessToken: token, tokenType: "Bearer", expiresIn: Int(lifetime), expiresAtUtc: expiry)
    }

    func currentUser(accessToken: String) async throws -> AuthenticatedUser {
        try await delay()
        return try user(for: accessToken)
    }

    func report(_ kind: ReportKind, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportResponse {
        try await delay()
        let user = try authenticatedUser()
        let access = OverviewAccess(user: user)
        guard access.canReadBalances else { throw rejected(403, "FORBIDDEN") }
        guard offset >= 0, (1...1000).contains(limit) else { throw rejected(400, "INVALID_REQUEST") }
        if scenario == .overviewErrorOnce && !hasFailedOverview {
            hasFailedOverview = true
            throw APIError.transport
        }
        if scenario == .reportsErrorOnce && !hasFailedReports {
            hasFailedReports = true
            throw APIError.transport
        }
        let data = try fixtures(currency)
        let own = access.ownBalancesOnly
        let rows: [[String: String]]
        let totals: [ReportCurrencyTotal]
        if scenario == .empty {
            rows = []; totals = []
        } else if kind == .accountBalances {
            let released = try releasedEscrow(currency: currency, partyId: own ? sellerID : nil)
            let payable = try (own ? data.ownPayable : data.payable).adding(released)
            let reserved = own ? data.ownReserved : data.reserved
            let available = try (own ? data.ownAvailable : data.available).adding(released)
            let reduction = released == .zero(currency) ? released : try MoneyAmount(amount: "-" + released.amount, currency: currency)
            let escrow = try (own ? data.ownEscrow : data.escrow).adding(reduction)
            rows = [
                accountRow(id: sellerID, type: "Payable", currency: currency, balance: payable, reserved: reserved, available: available),
                accountRow(id: partnerID, type: "Escrow", currency: currency, balance: escrow, reserved: .zero(currency), available: .zero(currency))
            ]
            let credit = try payable.adding(escrow)
            totals = [ReportCurrencyTotal(currency: currency, amounts: ["debit": MoneyAmount.zero(currency).amount,
                                                                       "credit": credit.amount, "reserved": reserved.amount])]
        } else {
            let paid = own ? data.ownPaid : data.paid
            let reserved = own ? data.ownReserved : data.reserved
            rows = [payoutRow(id: sellerID, currency: currency, amount: paid, reserved: .zero(currency), paid: paid),
                    payoutRow(id: partnerID, currency: currency, amount: reserved, reserved: reserved, paid: .zero(currency))]
            totals = [ReportCurrencyTotal(currency: currency, amounts: ["amount": try paid.adding(reserved).amount,
                                                                       "reserved": reserved.amount, "paid": paid.amount])]
        }
        return ReportResponse(kind: kind.rawValue,
                              filter: ReportFilter(currency: currency.rawValue, partyId: own ? sellerID : nil,
                                                   from: nil, to: nil, cutSequence: nil, batchId: nil),
                              columns: kind == .accountBalances
                                ? ["accountId", "partyId", "accountType", "currency", "debit", "credit", "balance", "reserved", "available"]
                                : ["instructionId", "batchId", "reference", "businessDate", "partyId", "currency", "amount", "reserved", "paid"],
                              rows: Array(rows.dropFirst(offset).prefix(limit)), recordCount: rows.count,
                              offset: offset, limit: limit, totals: totals)
    }

    func settlements(currency: LedgerCurrency?, offset: Int, limit: Int) async throws -> SettlementPage {
        try await delay()
        let user = try authenticatedUser()
        let access = OverviewAccess(user: user)
        guard access.canReadSettlements else { throw rejected(403, "FORBIDDEN") }
        guard offset >= 0, (1...100).contains(limit) else { throw rejected(400, "INVALID_REQUEST") }
        if !hasFailedSettlements && (scenario == .settlementsErrorOnce || (scenario == .settlementsPageErrorOnce && offset > 0)) {
            hasFailedSettlements = true
            throw APIError.transport
        }
        var items: [SettlementListItem] = []
        if scenario != .empty {
            for index in 0..<42 {
                let itemCurrency = LedgerCurrency.allCases[index % LedgerCurrency.allCases.count]
                if let currency, currency != itemCurrency { continue }
                let fixture = try fixtures(itemCurrency)
                items.append(SettlementListItem(
                    id: UUID(uuidString: String(format: "20000000-0000-0000-0000-%012d", index + 1))!,
                    postedAtUtc: fixtureDate.addingTimeInterval(-Double(index + 1) * 3600), currency: itemCurrency,
                    gross: access.ownSettlementsOnly ? nil : fixture.gross,
                    clientId: access.ownSettlementsOnly ? nil : "demo-client",
                    tradeId: access.ownSettlementsOnly ? nil : "DEMO-\(itemCurrency.rawValue)-\(88412 - index)",
                    allocations: access.ownSettlementsOnly ? [OwnAllocation(component: "Payable", amount: fixture.allocation)] : nil))
            }
        }
        return SettlementPage(items: Array(items.dropFirst(offset).prefix(limit)), offset: offset, limit: limit,
                              hasMore: offset < items.count && items.count - offset > limit)
    }

    func delay() async throws { try await Task.sleep(for: latency) }
    private func user(for token: String) throws -> AuthenticatedUser {
        guard let value = tokens[token], value.expires > now() else {
            if credential?.accessToken == token { onUnauthorized?() }
            throw rejected(401, "UNAUTHENTICATED")
        }
        return value.user
    }
    func authenticatedUser() throws -> AuthenticatedUser {
        guard let credential else { throw rejected(401, "UNAUTHENTICATED") }
        return try user(for: credential.accessToken)
    }
    private var invalidCredentials: APIError { rejected(401, "INVALID_CREDENTIALS") }
    func rejected(_ status: Int, _ code: String) -> APIError {
        .rejected(status: status, problem: APIProblem(code: code, message: nil, title: nil, correlationId: "mock", errors: nil), retryAfter: nil)
    }

    private func accountRow(id: UUID, type: String, currency: LedgerCurrency, balance: MoneyAmount,
                            reserved: MoneyAmount, available: MoneyAmount) -> [String: String] {
        ["accountId": id.uuidString, "partyId": sellerID.uuidString, "accountType": type, "currency": currency.rawValue,
         "debit": MoneyAmount.zero(currency).amount, "credit": balance.amount, "balance": balance.amount,
         "reserved": reserved.amount, "available": available.amount]
    }
    private func payoutRow(id: UUID, currency: LedgerCurrency, amount: MoneyAmount, reserved: MoneyAmount, paid: MoneyAmount) -> [String: String] {
        ["instructionId": id.uuidString, "batchId": "30000000-0000-0000-0000-000000000001", "reference": "DEMO-PAYOUT",
         "businessDate": "2026-11-29", "partyId": sellerID.uuidString, "currency": currency.rawValue,
         "amount": amount.amount, "reserved": reserved.amount, "paid": paid.amount]
    }

    private struct Fixtures {
        let available, payable, reserved, escrow, paid: MoneyAmount
        let ownAvailable, ownPayable, ownReserved, ownEscrow, ownPaid, gross, allocation: MoneyAmount
    }
    private func fixtures(_ currency: LedgerCurrency) throws -> Fixtures {
        let values: [String]
        switch currency {
        case .usd:
            values = ["48290.45", "62410.45", "14120.00", "9420.00", "194820.00",
                      "1840.50", "1940.50", "100.00", "20.50", "4890.00", "250.00", "184.45"]
        case .jpy:
            values = ["428000", "470000", "42000", "18000", "1200000",
                      "42800", "44800", "2000", "1200", "158000", "42800", "31000"]
        case .kwd:
            values = ["4829.045", "6241.045", "1412.000", "942.000", "19482.000",
                      "184.050", "194.050", "10.000", "2.050", "489.000", "124.500", "91.850"]
        }
        let amounts = try values.map { try MoneyAmount(amount: $0, currency: currency) }
        return Fixtures(available: amounts[0], payable: amounts[1], reserved: amounts[2], escrow: amounts[3], paid: amounts[4],
                        ownAvailable: amounts[5], ownPayable: amounts[6], ownReserved: amounts[7], ownEscrow: amounts[8],
                        ownPaid: amounts[9], gross: amounts[10], allocation: amounts[11])
    }
}
