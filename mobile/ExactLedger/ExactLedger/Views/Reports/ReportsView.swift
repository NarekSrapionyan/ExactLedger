import SwiftUI

struct ReportsView: View {
    @Environment(\.ledgerTheme) private var theme
    let refreshRevision: Int
    let user: AuthenticatedUser
    let exportRepository: any ReportExportRepositoryProviding
    @State private var viewModel: ReportsViewModel
    init(refreshRevision: Int = 0, user: AuthenticatedUser, exportRepository: any ReportExportRepositoryProviding, repository: any ReportsRepositoryProviding) {
        self.refreshRevision = refreshRevision; self.user = user; self.exportRepository = exportRepository
        _viewModel = State(initialValue: ReportsViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    Text(L10n.exploreBalancesAndPayoutActivity).foregroundStyle(theme.secondary)
                    Picker(L10n.report, selection: $viewModel.kind) {
                        ForEach(ReportKind.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                    }.pickerStyle(.menu).font(theme.headline)
                    Picker(L10n.currency, selection: $viewModel.currency) {
                        ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)
                    Text(viewModel.kind == .accountBalances ? L10n.currentBalancesAllAccounts : L10n.allTimeAllPayoutBatches)
                        .font(.subheadline).foregroundStyle(theme.secondary)
                    if viewModel.isLoading {
                        ProgressView(L10n.loadingReport).frame(maxWidth: .infinity).padding()
                    } else if let error = viewModel.errorMessage {
                        ContentUnavailableView(L10n.unableToLoadReport, systemImage: "wifi.exclamationmark", description: Text(error))
                        Button(L10n.tryAgain) { Task { await viewModel.reload() } }.buttonStyle(LedgerPrimaryButtonStyle())
                    } else if viewModel.isCurrent {
                        totals
                        HStack {
                            Text(L10n.records).font(theme.headline)
                            Spacer()
                            Text(L10n.loadedRecordCount(viewModel.records.count, viewModel.recordCount)).font(.subheadline).foregroundStyle(theme.secondary)
                        }
                        if viewModel.records.isEmpty {
                            ContentUnavailableView(L10n.noRecords, systemImage: "doc.text.magnifyingglass",
                                                   description: Text(L10n.thereAreNoRecordsForThisReportAndCurrency))
                        }
                        ForEach(viewModel.records) { record in
                            NavigationLink {
                                ReportRecordView(record: record, kind: viewModel.kind, currency: viewModel.currency, columns: viewModel.columns)
                            } label: { recordCard(record) }.buttonStyle(.plain)
                        }
                        if let error = viewModel.pageErrorMessage {
                            Text(error).font(.footnote).foregroundStyle(theme.error)
                            Button(L10n.refreshReport) { Task { await viewModel.reload() } }
                        }
                        if viewModel.hasMore {
                            Button { Task { await viewModel.loadMore() } } label: {
                                if viewModel.isLoadingMore { ProgressView() } else { Text(L10n.loadMoreRecords) }
                            }.buttonStyle(LedgerPrimaryButtonStyle()).disabled(viewModel.isLoadingMore)
                        }
                        if let date = viewModel.loadedAt {
                            Text(L10n.updatedValuePullToRefresh(String(date.formatted(date: .omitted, time: .shortened))))
                                .font(.caption).foregroundStyle(theme.secondary)
                        }
                    }
                }.padding(20)
            }
            .background(theme.background).foregroundStyle(theme.ink)
            .navigationTitle(L10n.reports)
            .task(id: viewModel.selection + String(refreshRevision)) { await viewModel.reload() }
            .toolbar {
                if !FinancialExportKind.allowed(for: user).isEmpty {
                    NavigationLink { ReportExportView(user: user, repository: exportRepository) } label: {
                        Label(L10n.clearingReportExports, systemImage: "square.and.arrow.up")
                    }
                }
            }
            .refreshable { await viewModel.reload() }
        }
    }

    private var totals: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label(L10n.fullReportTotals, systemImage: "chart.bar.xaxis").font(theme.headline)
            ForEach(viewModel.kind.totalColumns, id: \.self) { column in
                if let amount = viewModel.totals[column] {
                    LabeledContent(ReportKind.label(column), value: amount.formatted).monospacedDigit()
                }
            }
            Text(L10n.fullReportRecordCount(viewModel.recordCount))
                .font(.caption).foregroundStyle(theme.secondary)
        }.ledgerCard()
    }

    private func recordCard(_ record: ReportRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(record.values[viewModel.kind == .accountBalances ? "accountType" : "reference"].map { viewModel.kind == .accountBalances ? L10n.displayValue($0) : $0 } ?? viewModel.kind.title,
                      systemImage: viewModel.kind.symbol).font(theme.headline)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(theme.secondary)
            }
            ForEach(viewModel.kind == .accountBalances ? ["balance", "reserved", "available"] : ["amount", "reserved", "paid"], id: \.self) { column in
                if let text = record.values[column], let amount = try? MoneyAmount(amount: text, currency: viewModel.currency) {
                    LabeledContent(ReportKind.label(column), value: amount.formatted).font(.subheadline).monospacedDigit()
                }
            }
            if let date = record.values["businessDate"] {
                Text(L10n.businessDateValue(String(date))).font(.caption).foregroundStyle(theme.secondary)
            }
            Text(L10n.idValue(String(record.id.uuidString))).font(.caption2).foregroundStyle(theme.secondary)
        }.ledgerCard()
    }
}

private struct ReportRecordView: View {
    @Environment(\.ledgerTheme) private var theme
    let record: ReportRecord
    let kind: ReportKind
    let currency: LedgerCurrency
    let columns: [String]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(columns, id: \.self) { column in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(ReportKind.label(column)).font(.caption).foregroundStyle(theme.secondary)
                        Text(display(column)).textSelection(.enabled)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }.ledgerCard().padding(20)
        }
        .background(theme.background).foregroundStyle(theme.ink)
        .navigationTitle(L10n.recordDetails).navigationBarTitleDisplayMode(.inline)
    }
    private func display(_ column: String) -> String {
        let value = record.values[column] ?? ""
        if kind.moneyColumns.contains(column), let amount = try? MoneyAmount(amount: value, currency: currency) { return amount.formatted }
        if column == "accountType" { return L10n.displayValue(value) }
        return value.isEmpty ? L10n.notAvailable : value
    }
}
