import SwiftUI

struct OverviewView: View {
    @State private var viewModel: OverviewViewModel
    @State private var showsAccount = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let session: AuthSession
    let signOut: () -> Void
    let showAllSettlements: (() -> Void)?

    init(session: AuthSession, repository: any OverviewRepositoryProviding, signOut: @escaping () -> Void,
         showAllSettlements: (() -> Void)? = nil) {
        self.session = session
        self.signOut = signOut
        self.showAllSettlements = showAllSettlements
        _viewModel = State(initialValue: OverviewViewModel(user: session.user, repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text(viewModel.access.roleLabel).font(.subheadline).foregroundStyle(LedgerTheme.secondary)
                    VStack(alignment: .leading, spacing: 10) {
                        Picker("Currency", selection: $viewModel.currency) {
                            ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("overview.currency")
                        Label("Currencies are tracked separately and never combined.", systemImage: "info.circle")
                            .font(.caption).foregroundStyle(LedgerTheme.secondary)
                    }
                    if viewModel.isLoading {
                        ProgressView("Loading \(viewModel.currency.rawValue) overview…")
                            .frame(maxWidth: .infinity, minHeight: 200)
                    } else if let error = viewModel.errorMessage {
                        VStack(alignment: .leading, spacing: 16) {
                            Label("Unable to load overview", systemImage: "exclamationmark.circle").font(.headline)
                            Text(error).font(.subheadline).foregroundStyle(LedgerTheme.secondary)
                            Button("Try again") { Task { await viewModel.load() } }.buttonStyle(LedgerPrimaryButtonStyle())
                        }.overviewCard()
                    } else if let snapshot = viewModel.snapshot, snapshot.currency == viewModel.currency {
                        if let summary = snapshot.summary {
                            balanceSummary(summary)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .top), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2), spacing: 12) {
                                metric("Held in escrow", amount: summary.escrow, icon: "lock.shield")
                                metric("Reserved for payout", amount: summary.reserved, icon: "clock.arrow.circlepath")
                            }
                            DisclosureGroup("Understanding your balances") {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text("Available for payout is the payable ledger balance after reserved funds. Escrow is held separately.")
                                    Text("Confirmed payouts is an all-time total for the selected currency.")
                                    Text("Clearing uses simulated bank confirmation. Exporting a CSV does not execute a bank transfer.")
                                }.font(.subheadline).foregroundStyle(LedgerTheme.secondary).padding(.top, 12)
                            }.font(.subheadline.weight(.medium)).overviewCard()
                        } else {
                            Label("Balance summaries are not included in your account’s permissions.", systemImage: "lock.shield")
                                .font(.subheadline).foregroundStyle(LedgerTheme.secondary).overviewCard()
                        }
                        if viewModel.access.canReadSettlements { settlements(snapshot) }
                        Text("Updated \(snapshot.loadedAt.formatted(date: .abbreviated, time: .shortened))")
                            .font(.caption).foregroundStyle(LedgerTheme.secondary).frame(maxWidth: .infinity)
                    }
                }
                .padding(16).frame(maxWidth: 600).frame(maxWidth: .infinity)
            }
            .background(LedgerTheme.background)
            .foregroundStyle(LedgerTheme.ink)
            .navigationTitle("Overview")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showsAccount = true } label: { Image(systemName: "person.crop.circle") }
                        .accessibilityLabel("Your account")
                }
            }
            .refreshable { await viewModel.load() }
            .task(id: viewModel.currency) { await viewModel.load() }
            .sheet(isPresented: $showsAccount) {
                AuthenticatedSessionView(session: session) { showsAccount = false; signOut() }
            }
        }.tint(LedgerTheme.accent)
    }

    private func balanceSummary(_ summary: OverviewSummary) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top) {
                Text(viewModel.access.ownBalancesOnly ? "Your available for payout" : "Available for payout").font(.headline)
                Spacer(minLength: 8)
                Text("Payable").font(.caption.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 5)
                    .background(LedgerTheme.accent.opacity(0.1), in: Capsule())
            }
            Text(summary.available.formatted).font(.largeTitle.bold()).monospacedDigit()
                .foregroundStyle(LedgerTheme.accent).textSelection(.enabled).accessibilityIdentifier("overview.available")
            Divider()
            amountRow("Payable ledger balance", amount: summary.payable)
            amountRow("Confirmed payouts · All time", amount: summary.confirmedPayouts)
        }.overviewCard()
    }

    private func metric(_ title: String, amount: MoneyAmount, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(LedgerTheme.accent).accessibilityHidden(true)
            amountRow(title, amount: amount)
        }.frame(maxWidth: .infinity, alignment: .leading).overviewCard()
    }

    private func amountRow(_ title: String, amount: MoneyAmount) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.subheadline).foregroundStyle(LedgerTheme.secondary)
            Text(amount.formatted).font(.body.weight(.semibold)).monospacedDigit().textSelection(.enabled)
        }
    }

    private func settlements(_ snapshot: OverviewSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewModel.access.ownSettlementsOnly ? "Your recent settlements" : "Recent settlements")
                .font(.title2.bold()).accessibilityAddTraits(.isHeader)
            if snapshot.settlements.isEmpty {
                ContentUnavailableView("No settlements yet", systemImage: "tray",
                                       description: Text("No \(snapshot.currency.rawValue) settlements are available to your account."))
                    .overviewCard()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(snapshot.settlements.enumerated()), id: \.element.id) { index, item in
                        if index > 0 { Divider().padding(.vertical, 16) }
                        SettlementSummaryRow(item: item)
                    }
                }.overviewCard()
                if snapshot.hasMoreSettlements {
                    if let showAllSettlements {
                        Button("View all settlements", action: showAllSettlements)
                            .font(.subheadline.weight(.semibold))
                    } else {
                        Text("Showing the 5 most recent settlements in this currency.").font(.caption).foregroundStyle(LedgerTheme.secondary)
                    }
                }
            }
        }
    }
}

private struct SettlementSummaryRow: View {
    let item: SettlementListItem
    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 12) {
                Text("Settlement ID").font(.caption).foregroundStyle(LedgerTheme.secondary)
                Text(item.id.uuidString).font(.caption.monospaced()).textSelection(.enabled)
                if let client = item.clientId { Text("Client: \(client)").font(.subheadline) }
                if let allocations = item.allocations {
                    Text("Your permitted allocations").font(.subheadline.bold())
                    ForEach(Array(allocations.enumerated()), id: \.offset) { _, allocation in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(allocation.component).font(.caption)
                            Text(allocation.amount.formatted).font(.body.monospacedDigit())
                        }
                    }
                }
            }.padding(.top, 12)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(item.tradeId ?? "Settlement \(item.id.uuidString.suffix(8))").font(.subheadline.weight(.semibold)).foregroundStyle(LedgerTheme.ink)
                Text(item.postedAtUtc.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(LedgerTheme.secondary)
                if let gross = item.gross {
                    Text(gross.formatted).font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(LedgerTheme.ink)
                } else {
                    Text("Your allocations · \(item.currency.rawValue)").font(.subheadline).foregroundStyle(LedgerTheme.accent)
                }
            }
        }
    }
}

private extension View {
    func overviewCard() -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(LedgerTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(LedgerTheme.outline, lineWidth: 0.5))
    }
}
