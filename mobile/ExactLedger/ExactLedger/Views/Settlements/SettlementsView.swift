import SwiftUI

struct SettlementsView: View {
    @Environment(\.ledgerTheme) private var theme
    @State private var viewModel: SettlementsViewModel
    private let user: AuthenticatedUser
    private let detailRepository: any SettlementDetailRepositoryProviding
    private let access: OverviewAccess

    init(user: AuthenticatedUser, repository: any SettlementsRepositoryProviding, detailRepository: any SettlementDetailRepositoryProviding) {
        self.user = user
        self.detailRepository = detailRepository
        access = OverviewAccess(user: user)
        _viewModel = State(initialValue: SettlementsViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    Text(access.roleLabel).font(.subheadline).foregroundStyle(theme.secondary)
                    Picker(L10n.filterByCurrency, selection: $viewModel.filter) {
                        ForEach(SettlementFilter.allCases) { Text($0.title).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("settlements.currency")

                    if viewModel.isLoading {
                        ProgressView(L10n.loadingSettlements).frame(maxWidth: .infinity, minHeight: 180)
                    } else if let error = viewModel.errorMessage {
                        errorCard(error) { Task { await viewModel.reload() } }
                    } else if viewModel.loadedFilter == viewModel.filter {
                        if viewModel.visibleItems.isEmpty {
                            ContentUnavailableView(
                                viewModel.searchText.isEmpty ? L10n.noSettlementsYet : L10n.noMatchingSettlements,
                                systemImage: viewModel.searchText.isEmpty ? "tray" : "magnifyingglass",
                                description: Text(viewModel.searchText.isEmpty
                                                  ? L10n.noSettlementsInThisCurrencyAreAvailableToYourAccount
                                                  : L10n.searchAppliesToLoadedRecordsTryAnotherReferenceOrLoadMoreRecordsBelow))
                        }
                        ForEach(viewModel.visibleItems) { item in
                            NavigationLink {
                                SettlementSummaryView(item: item, user: user, repository: detailRepository)
                            } label: {
                                SettlementListRow(item: item)
                            }
                            .buttonStyle(.plain)
                        }
                        if let error = viewModel.pageErrorMessage {
                            errorCard(error) { Task { await viewModel.loadMore() } }
                        } else if viewModel.hasMore {
                            Button {
                                Task { await viewModel.loadMore() }
                            } label: {
                                HStack {
                                    if viewModel.isLoadingMore { ProgressView().tint(theme.onAccent) }
                                    Text(viewModel.isLoadingMore ? L10n.loadingMore : L10n.loadMoreSettlements)
                                }
                            }
                            .buttonStyle(LedgerPrimaryButtonStyle())
                            .disabled(viewModel.isLoadingMore)
                            .accessibilityIdentifier("settlements.loadMore")
                        }
                        if !viewModel.items.isEmpty {
                            Text(L10n.loadedSettlementCount(viewModel.items.count))
                                .font(.caption).foregroundStyle(theme.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(16).frame(maxWidth: 600).frame(maxWidth: .infinity)
            }
            .background(theme.background)
            .foregroundStyle(theme.ink)
            .navigationTitle(L10n.settlements)
            .searchable(text: $viewModel.searchText, prompt: L10n.searchLoadedSettlements)
            .refreshable { await viewModel.reload() }
            .task(id: viewModel.filter) { await viewModel.loadIfNeeded() }
        }
        .tint(theme.accent)
    }

    private func errorCard(_ message: String, retry: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(L10n.unableToLoadSettlements, systemImage: "exclamationmark.circle").font(theme.headline)
            Text(message).font(.subheadline).foregroundStyle(theme.secondary)
            Button(L10n.tryAgain, action: retry).buttonStyle(LedgerPrimaryButtonStyle())
                .disabled(viewModel.isLoadingMore)
        }.ledgerCard()
    }
}

private struct SettlementListRow: View {
    @Environment(\.ledgerTheme) private var theme
    let item: SettlementListItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text(item.tradeId ?? L10n.settlementReference(String(item.id.uuidString.suffix(8))))
                    .font(theme.headline).foregroundStyle(theme.ink)
                Text(L10n.postedValue(String(item.postedAtUtc.formatted(date: .abbreviated, time: .shortened))))
                    .font(.caption).foregroundStyle(theme.secondary)
                if let client = item.clientId {
                    Text(client).font(.caption).foregroundStyle(theme.secondary)
                }
                if let gross = item.gross {
                    Text(gross.formatted).font(.body.weight(.semibold)).monospacedDigit()
                } else {
                    Text(L10n.yourAllocationsValue(String(item.currency.rawValue))).font(.subheadline).foregroundStyle(theme.accent)
                    ForEach(Array((item.allocations ?? []).enumerated()), id: \.offset) { _, allocation in
                        Text(L10n.allocationAmount(L10n.displayValue(allocation.component), String(allocation.amount.formatted))).font(.subheadline).monospacedDigit()
                    }
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(theme.secondary).accessibilityHidden(true)
        }.ledgerCard()
    }
}
