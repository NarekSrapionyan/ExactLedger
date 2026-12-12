import SwiftUI

struct StatementsView: View {
    @Environment(\.ledgerTheme) private var theme
    let refreshRevision: Int
    let user: AuthenticatedUser
    let exportRepository: any ReportExportRepositoryProviding
    @State private var viewModel: StatementsViewModel
    init(refreshRevision: Int = 0, exportRepository: any ReportExportRepositoryProviding, user: AuthenticatedUser, repository: any StatementsRepositoryProviding) {
        self.refreshRevision = refreshRevision; self.user = user; self.exportRepository = exportRepository
        _viewModel = State(initialValue: StatementsViewModel(partyId: user.partyId, repository: repository))
    }
    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    Text(L10n.yourAllocationsEscrowActivityAndPayouts).foregroundStyle(theme.secondary)
                    Picker(L10n.currency, selection: $viewModel.currency) {
                        ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag($0) }
                    }.pickerStyle(.segmented)
                    Text(L10n.allTimeYourBeneficiaryAccount).font(.subheadline).foregroundStyle(theme.secondary)
                    if viewModel.isLoading {
                        ProgressView(L10n.loadingStatement).frame(maxWidth: .infinity).padding()
                    } else if let error = viewModel.errorMessage {
                        ContentUnavailableView(L10n.statementUnavailable, systemImage: "doc.text.magnifyingglass", description: Text(error))
                        Button(L10n.tryAgain) { Task { await viewModel.reload() } }.buttonStyle(LedgerPrimaryButtonStyle())
                    } else if viewModel.isCurrent {
                        VStack(alignment: .leading, spacing: 14) {
                            Label(L10n.statementTotals, systemImage: "doc.text").font(theme.headline)
                            ForEach(StatementEntry.totalColumns, id: \.self) { key in
                                if let amount = viewModel.totals[key] {
                                    LabeledContent(StatementEntry.label(key), value: amount.formatted).monospacedDigit()
                                }
                            }
                            Text(L10n.totalsCoverTheFullStatementNetEscrowMovementIncludesHoldsAndReleasesTheseAreActivityTotals)
                                .font(.caption).foregroundStyle(theme.secondary)
                        }.ledgerCard()
                        HStack {
                            Text(L10n.activity).font(theme.headline)
                            Spacer()
                            Text(L10n.loadedRecordCount(viewModel.records.count, viewModel.recordCount)).font(.caption)
                        }
                        if viewModel.records.isEmpty {
                            ContentUnavailableView(L10n.noActivity, systemImage: "doc.text", description: Text(L10n.noStatementEntriesInThisCurrencyYet))
                        }
                        ForEach(viewModel.records) { entry in
                            NavigationLink { detail(entry) } label: {
                                VStack(alignment: .leading, spacing: 10) {
                                    HStack {
                                        Label(eventTitle(entry.event), systemImage: "list.bullet.rectangle").font(theme.headline)
                                        Spacer()
                                        Image(systemName: "chevron.right").font(.caption)
                                    }
                                    Text(entry.postedAt.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(theme.secondary)
                                    Text(L10n.displayValue(entry.accountType)).font(.subheadline)
                                    ForEach(StatementEntry.moneyColumns, id: \.self) { key in
                                        if let amount = entry.amounts[key], amount != .zero(viewModel.currency) {
                                            LabeledContent(StatementEntry.label(key), value: amount.formatted).font(.subheadline).monospacedDigit()
                                        }
                                    }
                                }.ledgerCard()
                            }.buttonStyle(.plain)
                        }
                        if let error = viewModel.pageErrorMessage {
                            Text(error).foregroundStyle(theme.error).font(.footnote)
                            Button(L10n.refreshStatement) { Task { await viewModel.reload() } }
                        }
                        if viewModel.hasMore {
                            Button { Task { await viewModel.loadMore() } } label: {
                                if viewModel.isLoadingMore { ProgressView() } else { Text(L10n.loadMoreActivity) }
                            }.buttonStyle(LedgerPrimaryButtonStyle()).disabled(viewModel.isLoadingMore)
                        }
                        Text(L10n.datesShownInLocalTimeEntriesFollowStatementOrder).font(.caption).foregroundStyle(theme.secondary)
                    }
                }.padding(20)
            }
            .background(theme.background).foregroundStyle(theme.ink)
            .navigationTitle(L10n.statements)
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
    private func eventTitle(_ event: String) -> String { L10n.displayValue(event) }
    private func detail(_ entry: StatementEntry) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(eventTitle(entry.event)).font(.title2.bold())
                Text(entry.postedAt.formatted())
                Text(L10n.accountTypeValue(L10n.displayValue(entry.accountType)))
                ForEach(StatementEntry.moneyColumns, id: \.self) { key in
                    if let amount = entry.amounts[key] { LabeledContent(StatementEntry.label(key), value: amount.formatted) }
                }
                Divider()
                Text(L10n.entryValue(String(entry.id)))
                Text(L10n.beneficiaryValue(String(entry.partyId.uuidString)))
                if let id = entry.journalEntryId { Text(L10n.journalValue(String(id.uuidString))) }
                if let id = entry.accountId { Text(L10n.accountValue(String(id.uuidString))) }
            }.textSelection(.enabled).ledgerCard().padding(20)
        }.background(theme.background).foregroundStyle(theme.ink)
            .navigationTitle(L10n.entryDetails).navigationBarTitleDisplayMode(.inline)
    }
}
