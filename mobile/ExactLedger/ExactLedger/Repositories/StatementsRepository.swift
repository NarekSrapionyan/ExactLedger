import Foundation

@MainActor protocol StatementsRepositoryProviding {
    func load(partyId: UUID, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> StatementPage
}

@MainActor final class StatementsRepository: StatementsRepositoryProviding {
    private let apiService: any StatementsAPIProviding
    init(apiService: any StatementsAPIProviding) { self.apiService = apiService }

    func load(partyId: UUID, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> StatementPage {
        let page = try await apiService.statement(partyId: partyId, currency: currency, offset: offset, limit: limit)
        guard page.kind == "payee-statement", page.filter.partyId == partyId, page.filter.currency == currency.rawValue,
              page.offset == offset, page.limit == limit, (0...100_000).contains(page.recordCount), offset <= page.recordCount,
              page.rows.count <= min(limit, page.recordCount - offset), !page.rows.isEmpty || offset == page.recordCount,
              Set(page.columns) == Set(StatementEntry.columns), page.columns.count == StatementEntry.columns.count,
              page.totals.count <= 1, page.totals.allSatisfy({ $0.currency == currency }) else { throw APIError.invalidResponse }
        let fractional = ISO8601DateFormatter(); fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let plain = ISO8601DateFormatter()
        let records = try page.rows.map { row -> StatementEntry in
            guard let id = row["id"], !id.isEmpty, let event = row["event"], !event.isEmpty,
                  let dateText = row["postedAtUtc"], let date = fractional.date(from: dateText) ?? plain.date(from: dateText),
                  row["currency"] == currency.rawValue, row["partyId"].flatMap(UUID.init(uuidString:)) == partyId,
                  let type = row["accountType"], ["Payable", "Escrow"].contains(type),
                  let journal = row["journalEntryId"], let account = row["accountId"],
                  (journal.isEmpty || UUID(uuidString: journal) != nil), (account.isEmpty || UUID(uuidString: account) != nil)
            else { throw APIError.invalidResponse }
            var amounts: [String: MoneyAmount] = [:]
            for column in StatementEntry.moneyColumns {
                guard let value = row[column] else { throw APIError.invalidResponse }
                amounts[column] = try MoneyAmount(amount: value, currency: currency)
            }
            return StatementEntry(id: id, event: event, postedAt: date, accountType: type, partyId: partyId,
                                  journalEntryId: UUID(uuidString: journal), accountId: UUID(uuidString: account), amounts: amounts)
        }
        guard Set(records.map(\.id)).count == records.count else { throw APIError.invalidResponse }
        var totals: [String: MoneyAmount] = [:]
        for column in StatementEntry.totalColumns {
            if let value = page.totals.first?.amounts[column] { totals[column] = try MoneyAmount(amount: value, currency: currency) }
            else if page.recordCount == 0 && page.totals.isEmpty { totals[column] = .zero(currency) }
            else { throw APIError.invalidResponse }
        }
        return StatementPage(records: records, recordCount: page.recordCount, totals: totals)
    }
}
