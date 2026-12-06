import Foundation

@MainActor
protocol ReportsRepositoryProviding {
    func load(kind: ReportKind, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportPage
}

@MainActor
final class ReportsRepository: ReportsRepositoryProviding {
    private let apiService: any ReportsAPIProviding
    init(apiService: any ReportsAPIProviding) { self.apiService = apiService }

    func load(kind: ReportKind, currency: LedgerCurrency, offset: Int, limit: Int) async throws -> ReportPage {
        let page = try await apiService.report(kind, currency: currency, offset: offset, limit: limit)
        guard page.kind == kind.rawValue, page.filter.currency == currency.rawValue,
              page.offset == offset, page.limit == limit, (0...100_000).contains(page.recordCount),
              offset <= page.recordCount, page.rows.count <= min(limit, page.recordCount - offset),
              !page.rows.isEmpty || offset == page.recordCount,
              Set(page.columns).count == page.columns.count,
              page.columns.contains(kind.identityColumn), page.columns.contains("currency"),
              Set(kind.moneyColumns).isSubset(of: Set(page.columns)),
              page.totals.count <= 1, page.totals.allSatisfy({ $0.currency == currency }) else { throw APIError.invalidResponse }
        let records = try page.rows.map { row -> ReportRecord in
            guard let id = row[kind.identityColumn].flatMap(UUID.init(uuidString:)),
                  row["currency"] == currency.rawValue,
                  page.columns.allSatisfy({ row[$0] != nil }) else { throw APIError.invalidResponse }
            for column in kind.moneyColumns {
                guard let amount = row[column] else { throw APIError.invalidResponse }
                _ = try MoneyAmount(amount: amount, currency: currency)
            }
            return ReportRecord(id: id, values: row)
        }
        guard Set(records.map(\.id)).count == records.count else { throw APIError.invalidResponse }
        var totals: [String: MoneyAmount] = [:]
        for column in kind.totalColumns {
            if let amount = page.totals.first?.amounts[column] {
                totals[column] = try MoneyAmount(amount: amount, currency: currency)
            } else if page.recordCount == 0 && page.totals.isEmpty {
                totals[column] = .zero(currency)
            } else { throw APIError.invalidResponse }
        }
        return ReportPage(columns: page.columns, records: records, recordCount: page.recordCount, totals: totals)
    }
}
