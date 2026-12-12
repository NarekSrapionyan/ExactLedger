import Foundation
@testable import AuthTestSupport

extension MockAPIService: StatementsAPIProviding {
    func statement(partyId: UUID, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportResponse {
        try await delay()
        let user = try authenticatedUser()
        let access = OverviewAccess(user: user)
        guard access.canReadBalances else { throw rejected(403, "FORBIDDEN") }
        guard !access.ownBalancesOnly || user.partyId == partyId else { throw rejected(404, "NOT_FOUND") }
        guard offset >= 0, (1...1000).contains(limit) else { throw rejected(400, "INVALID_REQUEST") }
        if scenario == .statementsErrorOnce && !hasFailedStatements {
            hasFailedStatements = true
            throw APIError.transport
        }
        var rows: [[String: String]] = []
        let formatter = ISO8601DateFormatter()
        let zero = MoneyAmount.zero(currency).amount
        // An illustrative activity history, independent of the balance fixtures.
        if scenario != .empty {
            let amount = currency == .usd ? "10.25" : currency == .jpy ? "600" : "1.025"
            for index in 0..<24 {
                let uuid = String(format: "60000000-0000-0000-0000-%012d", index + 1)
                let event = ["Settlement", "Reservation", "Refund", "Payout"][index % 4]
                var row = Dictionary(uniqueKeysWithValues: StatementEntry.moneyColumns.map { ($0, zero) })
                row.merge(["id": event == "Reservation" ? uuid : uuid + ":1", "event": event,
                           "postedAtUtc": formatter.string(from: fixtureDate.addingTimeInterval(-Double(index + 1) * 86400)),
                           "journalEntryId": event == "Reservation" ? "" : uuid,
                           "accountId": event == "Reservation" ? "" : sellerID.uuidString,
                           "accountType": "Payable", "partyId": partyId.uuidString, "currency": currency.rawValue]) { _, new in new }
                switch event {
                case "Settlement": row["grossAllocation"] = amount; row["credit"] = amount
                case "Reservation": row["reserved"] = amount
                case "Refund": row["deductions"] = amount; row["debit"] = amount
                default: row["confirmedPayouts"] = amount; row["debit"] = amount
                }
                rows.append(row)
            }
            for receipt in escrowReceipts.values where receipt.partyId == partyId && receipt.amount.currency == currency {
                for line in 1...2 {
                    var row = Dictionary(uniqueKeysWithValues: StatementEntry.moneyColumns.map { ($0, zero) })
                    row.merge(["id": receipt.journalEntryId.uuidString + ":\(line)", "event": "EscrowRelease",
                               "postedAtUtc": formatter.string(from: receipt.releasedAtUtc), "journalEntryId": receipt.journalEntryId.uuidString,
                               "accountId": (line == 1 ? partnerID : sellerID).uuidString, "accountType": line == 1 ? "Escrow" : "Payable",
                               "partyId": partyId.uuidString, "currency": currency.rawValue]) { _, new in new }
                    row[line == 1 ? "debit" : "credit"] = receipt.amount.amount
                    if line == 1 { row["heldEscrow"] = "-" + receipt.amount.amount; row["releasedEscrow"] = receipt.amount.amount }
                    rows.append(row)
                }
            }
        }
        rows.sort { $0["id"]! < $1["id"]! }
        var totals: [String: String] = [:]
        for column in StatementEntry.totalColumns {
            totals[column] = try rows.reduce(MoneyAmount.zero(currency)) { try $0.adding(MoneyAmount(amount: $1[column]!, currency: currency)) }.amount
        }
        return ReportResponse(kind: "payee-statement", filter: ReportFilter(currency: currency.rawValue, partyId: partyId, from: nil, to: nil, cutSequence: nil, batchId: nil),
                              columns: StatementEntry.columns, rows: Array(rows.dropFirst(offset).prefix(limit)), recordCount: rows.count,
                              offset: offset, limit: limit, totals: rows.isEmpty ? [] : [ReportCurrencyTotal(currency: currency, amounts: totals)])
    }
}
