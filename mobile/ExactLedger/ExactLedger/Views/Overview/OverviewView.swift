import SwiftUI

struct OverviewView: View {
    @Environment(\.ledgerTheme) private var theme
    @State private var viewModel: OverviewViewModel
    @State private var showsAccount = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let refreshRevision: Int
    let session: AuthSession
    let signOut: () -> Void
    let showAllSettlements: (() -> Void)?
    let detailRepository: (any SettlementDetailRepositoryProviding)?

    init(refreshRevision: Int = 0, session: AuthSession, repository: any OverviewRepositoryProviding,
         detailRepository: (any SettlementDetailRepositoryProviding)? = nil, signOut: @escaping () -> Void,
         showAllSettlements: (() -> Void)? = nil) {
        self.refreshRevision = refreshRevision
        self.detailRepository = detailRepository
        self.session = session
        self.signOut = signOut
        self.showAllSettlements = showAllSettlements
        _viewModel = State(initialValue: OverviewViewModel(user: session.user, repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    if theme.holiday { HolidayWelcome() }
                    Text(viewModel.access.roleLabel).font(.subheadline).foregroundStyle(theme.secondary)
                    VStack(alignment: .leading, spacing: 10) {
                        Picker(L10n.currency, selection: $viewModel.currency) {
                            ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityIdentifier("overview.currency")
                        Label(L10n.currenciesAreTrackedSeparatelyAndNeverCombined, systemImage: "info.circle")
                            .font(.caption).foregroundStyle(theme.secondary)
                    }
                    if viewModel.isLoading {
                        ProgressView(L10n.loadingValueOverview(String(viewModel.currency.rawValue)))
                            .frame(maxWidth: .infinity, minHeight: 200)
                    } else if let error = viewModel.errorMessage {
                        VStack(alignment: .leading, spacing: 16) {
                            Label(L10n.unableToLoadOverview, systemImage: "exclamationmark.circle").font(theme.headline)
                            Text(error).font(.subheadline).foregroundStyle(theme.secondary)
                            Button(L10n.tryAgain) { Task { await viewModel.load() } }.buttonStyle(LedgerPrimaryButtonStyle())
                        }.overviewCard()
                    } else if let snapshot = viewModel.snapshot, snapshot.currency == viewModel.currency {
                        if let summary = snapshot.summary {
                            balanceSummary(summary)
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .top), count: dynamicTypeSize.isAccessibilitySize ? 1 : 2), spacing: 12) {
                                metric(L10n.heldInEscrow, amount: summary.escrow, icon: "lock.shield")
                                metric(L10n.reservedForPayout, amount: summary.reserved, icon: "clock.arrow.circlepath")
                            }
                            DisclosureGroup(L10n.understandingYourBalances) {
                                VStack(alignment: .leading, spacing: 12) {
                                    Text(L10n.availableForPayoutIsThePayableLedgerBalanceAfterReservedFundsEscrowIsHeldSeparately)
                                    Text(L10n.confirmedPayoutsIsAnAllTimeTotalForTheSelectedCurrency)
                                    Text(L10n.clearingUsesSimulatedBankConfirmationExportingACSVDoesNotExecuteABankTransfer)
                                }.font(.subheadline).foregroundStyle(theme.secondary).padding(.top, 12)
                            }.font(.subheadline.weight(.medium)).overviewCard()
                        } else {
                            Label(L10n.balanceSummariesAreNotIncludedInYourAccountSPermissions, systemImage: "lock.shield")
                                .font(.subheadline).foregroundStyle(theme.secondary).overviewCard()
                        }
                        if viewModel.access.canReadSettlements { settlements(snapshot) }
                        Text(L10n.updatedValue(String(snapshot.loadedAt.formatted(date: .abbreviated, time: .shortened))))
                            .font(.caption).foregroundStyle(theme.secondary).frame(maxWidth: .infinity)
                    }
                }
                .padding(16).frame(maxWidth: 600).frame(maxWidth: .infinity)
            }
            .background(theme.background)
            .foregroundStyle(theme.ink)
            .navigationTitle(L10n.overview)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button { showsAccount = true } label: { Image(systemName: "person.crop.circle") }
                        .accessibilityLabel(L10n.yourAccount)
                }
            }
            .refreshable { await viewModel.load() }
            .task(id: viewModel.currency.rawValue + String(refreshRevision)) { await viewModel.load() }
            .sheet(isPresented: $showsAccount) {
                AuthenticatedSessionView(session: session) { showsAccount = false; signOut() }
            }
        }.tint(theme.accent)
    }

    private func balanceSummary(_ summary: OverviewSummary) -> some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(alignment: .top) {
                Text(viewModel.access.ownBalancesOnly ? L10n.yourAvailableForPayout : L10n.availableForPayout).font(theme.headline)
                Spacer(minLength: 8)
                Text(L10n.payable).font(.caption.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 5)
                    .background(theme.accent.opacity(0.1), in: Capsule())
            }
            Text(summary.available.formatted).font(.largeTitle.bold()).monospacedDigit()
                .foregroundStyle(theme.accent).textSelection(.enabled).accessibilityIdentifier("overview.available")
            Divider()
            amountRow(L10n.payableLedgerBalance, amount: summary.payable)
            amountRow(L10n.confirmedPayoutsAllTime, amount: summary.confirmedPayouts)
        }.overviewCard()
    }

    private func metric(_ title: String, amount: MoneyAmount, icon: String) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Image(systemName: icon).font(.title3).foregroundStyle(theme.accent).accessibilityHidden(true)
            amountRow(title, amount: amount)
        }.frame(maxWidth: .infinity, alignment: .leading).overviewCard()
    }

    private func amountRow(_ title: String, amount: MoneyAmount) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.subheadline).foregroundStyle(theme.secondary)
            Text(amount.formatted).font(.body.weight(.semibold)).monospacedDigit().textSelection(.enabled)
        }
    }

    private func settlements(_ snapshot: OverviewSnapshot) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(viewModel.access.ownSettlementsOnly ? L10n.yourRecentSettlements : L10n.recentSettlements)
                .font(.title2.bold()).accessibilityAddTraits(.isHeader)
            if snapshot.settlements.isEmpty {
                ContentUnavailableView(L10n.noSettlementsYet, systemImage: "tray",
                                       description: Text(L10n.noValueSettlementsAreAvailableToYourAccount(String(snapshot.currency.rawValue))))
                    .overviewCard()
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(snapshot.settlements.enumerated()), id: \.element.id) { index, item in
                        if index > 0 { Divider().padding(.vertical, 16) }
                        SettlementSummaryRow(item: item, user: session.user, detailRepository: detailRepository)
                    }
                }.overviewCard()
                if snapshot.hasMoreSettlements {
                    if let showAllSettlements {
                        Button(L10n.viewAllSettlements, action: showAllSettlements)
                            .font(.subheadline.weight(.semibold))
                    } else {
                        Text(L10n.showingThe5MostRecentSettlementsInThisCurrency).font(.caption).foregroundStyle(theme.secondary)
                    }
                }
            }
        }
    }
}

private struct SettlementSummaryRow: View {
    @Environment(\.ledgerTheme) private var theme
    let item: SettlementListItem
    let user: AuthenticatedUser
    let detailRepository: (any SettlementDetailRepositoryProviding)?
    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.settlementID).font(.caption).foregroundStyle(theme.secondary)
                Text(item.id.uuidString).font(.caption.monospaced()).textSelection(.enabled)
                if let client = item.clientId { Text(L10n.clientValue(String(client))).font(.subheadline) }
                if let allocations = item.allocations {
                    Text(L10n.yourPermittedAllocations).font(.subheadline.bold())
                    ForEach(Array(allocations.enumerated()), id: \.offset) { _, allocation in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L10n.displayValue(allocation.component)).font(.caption)
                            Text(allocation.amount.formatted).font(.body.monospacedDigit())
                        }
                    }
                }
                if let detailRepository {
                    NavigationLink {
                        SettlementSummaryView(item: item, user: user, repository: detailRepository)
                    } label: {
                        Label(L10n.settlementDetails, systemImage: "doc.text.magnifyingglass")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityIdentifier("overview.settlementDetails")
                }
            }.padding(.top, 12)
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                Text(item.tradeId ?? L10n.settlementReference(String(item.id.uuidString.suffix(8)))).font(.subheadline.weight(.semibold)).foregroundStyle(theme.ink)
                Text(item.postedAtUtc.formatted(date: .abbreviated, time: .shortened)).font(.caption).foregroundStyle(theme.secondary)
                if let gross = item.gross {
                    Text(gross.formatted).font(.body.weight(.semibold)).monospacedDigit().foregroundStyle(theme.ink)
                } else {
                    Text(L10n.yourAllocationsValue(String(item.currency.rawValue))).font(.subheadline).foregroundStyle(theme.accent)
                }
            }
        }
    }
}

private extension View {
    func overviewCard() -> some View { ledgerCard() }
}
