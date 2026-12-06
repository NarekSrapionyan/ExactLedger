import SwiftUI

struct SettlementsView: View {
    @State private var viewModel: SettlementsViewModel
    private let access: OverviewAccess

    init(user: AuthenticatedUser, repository: any SettlementsRepositoryProviding) {
        access = OverviewAccess(user: user)
        _viewModel = State(initialValue: SettlementsViewModel(repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    Text(access.roleLabel).font(.subheadline).foregroundStyle(LedgerTheme.secondary)
                    Picker("Filter by currency", selection: $viewModel.filter) {
                        ForEach(SettlementFilter.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("settlements.currency")

                    if viewModel.isLoading {
                        ProgressView("Loading settlements…").frame(maxWidth: .infinity, minHeight: 180)
                    } else if let error = viewModel.errorMessage {
                        errorCard(error) { Task { await viewModel.reload() } }
                    } else if viewModel.loadedFilter == viewModel.filter {
                        if viewModel.visibleItems.isEmpty {
                            ContentUnavailableView(
                                viewModel.searchText.isEmpty ? "No settlements yet" : "No matching settlements",
                                systemImage: viewModel.searchText.isEmpty ? "tray" : "magnifyingglass",
                                description: Text(viewModel.searchText.isEmpty
                                                  ? "No settlements in this currency are available to your account."
                                                  : "Search applies to loaded records. Try another reference or load more records below."))
                        }
                        ForEach(viewModel.visibleItems) { item in
                            NavigationLink {
                                SettlementSummaryView(item: item)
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
                                    if viewModel.isLoadingMore { ProgressView().tint(LedgerTheme.onAccent) }
                                    Text(viewModel.isLoadingMore ? "Loading more…" : "Load more settlements")
                                }
                            }
                            .buttonStyle(LedgerPrimaryButtonStyle())
                            .disabled(viewModel.isLoadingMore)
                            .accessibilityIdentifier("settlements.loadMore")
                        }
                        if !viewModel.items.isEmpty {
                            Text("\(viewModel.items.count) loaded · Search by reference, ID, or client")
                                .font(.caption).foregroundStyle(LedgerTheme.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }
                }
                .padding(16).frame(maxWidth: 600).frame(maxWidth: .infinity)
            }
            .background(LedgerTheme.background)
            .foregroundStyle(LedgerTheme.ink)
            .navigationTitle("Settlements")
            .searchable(text: $viewModel.searchText, prompt: "Search loaded settlements")
            .refreshable { await viewModel.reload() }
            .task(id: viewModel.filter) { await viewModel.loadIfNeeded() }
        }
        .tint(LedgerTheme.accent)
    }

    private func errorCard(_ message: String, retry: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Unable to load settlements", systemImage: "exclamationmark.circle").font(.headline)
            Text(message).font(.subheadline).foregroundStyle(LedgerTheme.secondary)
            Button("Try again", action: retry).buttonStyle(LedgerPrimaryButtonStyle())
                .disabled(viewModel.isLoadingMore)
        }.ledgerCard()
    }
}

private struct SettlementListRow: View {
    let item: SettlementListItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Text(item.tradeId ?? "Settlement \(item.id.uuidString.suffix(8))")
                    .font(.headline).foregroundStyle(LedgerTheme.ink)
                Text("Posted \(item.postedAtUtc.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption).foregroundStyle(LedgerTheme.secondary)
                if let client = item.clientId {
                    Text(client).font(.caption).foregroundStyle(LedgerTheme.secondary)
                }
                if let gross = item.gross {
                    Text(gross.formatted).font(.body.weight(.semibold)).monospacedDigit()
                } else {
                    Text("Your allocations · \(item.currency.rawValue)").font(.subheadline).foregroundStyle(LedgerTheme.accent)
                    ForEach(Array((item.allocations ?? []).enumerated()), id: \.offset) { _, allocation in
                        Text("\(allocation.component): \(allocation.amount.formatted)").font(.subheadline).monospacedDigit()
                    }
                }
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(LedgerTheme.secondary).accessibilityHidden(true)
        }.ledgerCard()
    }
}
