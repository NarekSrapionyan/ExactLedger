import SwiftUI

struct ReportsView: View {
    @State private var viewModel: ReportsViewModel
    init(repository: any ReportsRepositoryProviding) {
        _viewModel = State(initialValue: ReportsViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    Text("Explore balances and payout activity.").foregroundStyle(LedgerTheme.secondary)
                    Picker("Report", selection: $viewModel.kind) {
                        ForEach(ReportKind.allCases) { Label($0.title, systemImage: $0.symbol).tag($0) }
                    }.pickerStyle(.menu).font(.headline)
                    Picker("Currency", selection: $viewModel.currency) {
                        ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)
                    Text(viewModel.kind == .accountBalances ? "Current balances · All accounts" : "All time · All payout batches")
                        .font(.subheadline).foregroundStyle(LedgerTheme.secondary)
                    if viewModel.isLoading {
                        ProgressView("Loading report…").frame(maxWidth: .infinity).padding()
                    } else if let error = viewModel.errorMessage {
                        ContentUnavailableView("Unable to load report", systemImage: "wifi.exclamationmark", description: Text(error))
                        Button("Try again") { Task { await viewModel.reload() } }.buttonStyle(LedgerPrimaryButtonStyle())
                    } else if viewModel.isCurrent {
                        totals
                        HStack {
                            Text("Records").font(.headline)
                            Spacer()
                            Text("\(viewModel.records.count) of \(viewModel.recordCount)").font(.subheadline).foregroundStyle(LedgerTheme.secondary)
                        }
                        if viewModel.records.isEmpty {
                            ContentUnavailableView("No records", systemImage: "doc.text.magnifyingglass",
                                                   description: Text("There are no records for this report and currency."))
                        }
                        ForEach(viewModel.records) { record in
                            NavigationLink {
                                ReportRecordView(record: record, kind: viewModel.kind, currency: viewModel.currency, columns: viewModel.columns)
                            } label: { recordCard(record) }.buttonStyle(.plain)
                        }
                        if let error = viewModel.pageErrorMessage {
                            Text(error).font(.footnote).foregroundStyle(LedgerTheme.error)
                            Button("Refresh report") { Task { await viewModel.reload() } }
                        }
                        if viewModel.hasMore {
                            Button { Task { await viewModel.loadMore() } } label: {
                                if viewModel.isLoadingMore { ProgressView() } else { Text("Load more records") }
                            }.buttonStyle(LedgerPrimaryButtonStyle()).disabled(viewModel.isLoadingMore)
                        }
                        if let date = viewModel.loadedAt {
                            Text("Updated \(date.formatted(date: .omitted, time: .shortened)) · Pull to refresh")
                                .font(.caption).foregroundStyle(LedgerTheme.secondary)
                        }
                    }
                }.padding(20)
            }
            .background(LedgerTheme.background).foregroundStyle(LedgerTheme.ink)
            .navigationTitle("Reports")
            .task(id: viewModel.selection) { await viewModel.reload() }
            .refreshable { await viewModel.reload() }
        }
    }

    private var totals: some View {
        VStack(alignment: .leading, spacing: 14) {
            Label("Full report totals", systemImage: "chart.bar.xaxis").font(.headline)
            ForEach(viewModel.kind.totalColumns, id: \.self) { column in
                if let amount = viewModel.totals[column] {
                    LabeledContent(ReportKind.label(column), value: amount.formatted).monospacedDigit()
                }
            }
            Text("Totals cover all \(viewModel.recordCount) records, including records not yet loaded.")
                .font(.caption).foregroundStyle(LedgerTheme.secondary)
        }.ledgerCard()
    }

    private func recordCard(_ record: ReportRecord) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(record.values[viewModel.kind == .accountBalances ? "accountType" : "reference"] ?? viewModel.kind.title,
                      systemImage: viewModel.kind.symbol).font(.headline)
                Spacer()
                Image(systemName: "chevron.right").font(.caption).foregroundStyle(LedgerTheme.secondary)
            }
            ForEach(viewModel.kind == .accountBalances ? ["balance", "reserved", "available"] : ["amount", "reserved", "paid"], id: \.self) { column in
                if let text = record.values[column], let amount = try? MoneyAmount(amount: text, currency: viewModel.currency) {
                    LabeledContent(ReportKind.label(column), value: amount.formatted).font(.subheadline).monospacedDigit()
                }
            }
            if let date = record.values["businessDate"] {
                Text("Business date · \(date)").font(.caption).foregroundStyle(LedgerTheme.secondary)
            }
            Text("ID · \(record.id.uuidString)").font(.caption2).foregroundStyle(LedgerTheme.secondary)
        }.ledgerCard()
    }
}

private struct ReportRecordView: View {
    let record: ReportRecord
    let kind: ReportKind
    let currency: LedgerCurrency
    let columns: [String]
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(columns, id: \.self) { column in
                    VStack(alignment: .leading, spacing: 5) {
                        Text(ReportKind.label(column)).font(.caption).foregroundStyle(LedgerTheme.secondary)
                        Text(display(column)).textSelection(.enabled)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }.ledgerCard().padding(20)
        }
        .background(LedgerTheme.background).foregroundStyle(LedgerTheme.ink)
        .navigationTitle("Record details").navigationBarTitleDisplayMode(.inline)
    }
    private func display(_ column: String) -> String {
        let value = record.values[column] ?? ""
        if kind.moneyColumns.contains(column), let amount = try? MoneyAmount(amount: value, currency: currency) { return amount.formatted }
        return value.isEmpty ? "—" : value
    }
}
