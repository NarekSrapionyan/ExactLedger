import SwiftUI

struct StatementsView: View {
    @State private var viewModel: StatementsViewModel
    init(user: AuthenticatedUser, repository: any StatementsRepositoryProviding) {
        _viewModel = State(initialValue: StatementsViewModel(partyId: user.partyId, repository: repository))
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    Text("Your allocations, escrow activity, and payouts.").foregroundStyle(LedgerTheme.secondary)
                    Picker("Currency", selection: $viewModel.currency) {
                        ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)
                    Text("All time · Your beneficiary account").font(.subheadline).foregroundStyle(LedgerTheme.secondary)
                    if viewModel.isLoading {
                        ProgressView("Loading statement…").frame(maxWidth: .infinity).padding()
                    } else if let error = viewModel.errorMessage {
                        ContentUnavailableView("Statement unavailable", systemImage: "doc.text.magnifyingglass", description: Text(error))
                        Button("Try again") { Task { await viewModel.reload() } }.buttonStyle(LedgerPrimaryButtonStyle())
                    } else if viewModel.isCurrent {
                        VStack(alignment: .leading, spacing: 14) {
                            Label("Statement totals", systemImage: "doc.text").font(.headline)
                            ForEach(StatementEntry.totalColumns, id: \.self) { key in
                                if let amount = viewModel.totals[key] {
                                    LabeledContent(StatementEntry.label(key), value: amount.formatted).monospacedDigit()
                                }
                            }
                            Text("Totals cover the full statement. Net escrow movement includes holds and releases; these are activity totals, not current balances.")
                                .font(.caption).foregroundStyle(LedgerTheme.secondary)
                        }.ledgerCard()
                        HStack {
                            Text("Activity").font(.headline)
                            Spacer()
                            Text("\(viewModel.records.count) of \(viewModel.recordCount)").font(.caption)
                        }
                        if viewModel.records.isEmpty {
                            ContentUnavailableView("No activity", systemImage: "doc.text", description: Text("No statement entries in this currency yet."))
                        }
                        ForEach(viewModel.records) { entry in
                            NavigationLink { detail(entry) } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Label(eventTitle(entry.event), systemImage: "list.bullet.rectangle").font(.headline)
                                        Spacer()
                                        Image(systemName: "chevron.right").font(.caption)
                                    }
                                    Text(entry.postedAt.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(LedgerTheme.secondary)
                                    Text(entry.accountType).font(.subheadline)
                                    ForEach(StatementEntry.moneyColumns, id: \.self) { key in
                                        if let amount = entry.amounts[key], amount != .zero(viewModel.currency) {
                                            LabeledContent(StatementEntry.label(key), value: amount.formatted).font(.subheadline).monospacedDigit()
                                        }
                                    }
                                }.ledgerCard()
                            }.buttonStyle(.plain)
                        }
                        if let error = viewModel.pageErrorMessage {
                            Text(error).foregroundStyle(LedgerTheme.error).font(.footnote)
                            Button("Refresh statement") { Task { await viewModel.reload() } }
                        }
                        if viewModel.hasMore {
                            Button { Task { await viewModel.loadMore() } } label: {
                                if viewModel.isLoadingMore { ProgressView() } else { Text("Load more activity") }
                            }.buttonStyle(LedgerPrimaryButtonStyle()).disabled(viewModel.isLoadingMore)
                        }
                        Text("Dates shown in local time. Entries follow statement order.").font(.caption).foregroundStyle(LedgerTheme.secondary)
                    }
                }.padding(20)
            }
            .background(LedgerTheme.background).foregroundStyle(LedgerTheme.ink)
            .navigationTitle("Statements")
            .task(id: viewModel.selection) { await viewModel.reload() }
            .refreshable { await viewModel.reload() }
        }
    }
    private func eventTitle(_ event: String) -> String { event == "EscrowRelease" ? "Escrow release" : event }
    private func detail(_ entry: StatementEntry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(eventTitle(entry.event)).font(.title2.bold())
                Text(entry.postedAt.formatted())
                Text("Account type: \(entry.accountType)")
                ForEach(StatementEntry.moneyColumns, id: \.self) { key in
                    if let amount = entry.amounts[key] { LabeledContent(StatementEntry.label(key), value: amount.formatted) }
                }
                Divider()
                Text("Entry: \(entry.id)")
                Text("Beneficiary: \(entry.partyId.uuidString)")
                if let id = entry.journalEntryId { Text("Journal: \(id.uuidString)") }
                if let id = entry.accountId { Text("Account: \(id.uuidString)") }
            }.textSelection(.enabled).ledgerCard().padding(20)
        }.background(LedgerTheme.background).foregroundStyle(LedgerTheme.ink)
            .navigationTitle("Entry details").navigationBarTitleDisplayMode(.inline)
    }
}
