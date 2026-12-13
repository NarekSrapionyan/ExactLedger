import SwiftUI

struct EscrowView: View {
    @Environment(\.ledgerTheme) private var theme
    @State private var viewModel: EscrowViewModel

    init(user: AuthenticatedUser, repository: any EscrowRepositoryProviding) {
        _viewModel = State(initialValue: EscrowViewModel(user: user, repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    Text(L10n.trackFundsHeldUntilTheirReleaseDate)
                        .foregroundStyle(theme.secondary)
                    Picker(L10n.currency, selection: $viewModel.currency) {
                        Text(L10n.all).tag(Optional<LedgerCurrency>.none)
                        ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        Text(L10n.escrowHolds).font(theme.headline)
                        Spacer()
                        Picker(L10n.status, selection: $viewModel.status) {
                            ForEach(EscrowStatusFilter.allCases) { Text($0.title).tag($0) }
                        }
                        .pickerStyle(.menu)
                    }
                    if !viewModel.canRelease {
                        Label(L10n.yourRoleHasReadOnlyAccessToEscrow, systemImage: "lock")
                            .font(.footnote).foregroundStyle(theme.secondary)
                    }
                    if viewModel.isLoading {
                        ProgressView(L10n.loadingHolds).frame(maxWidth: .infinity).padding()
                    } else if let error = viewModel.errorMessage {
                        ContentUnavailableView(L10n.unableToLoadEscrow, systemImage: "wifi.exclamationmark", description: Text(error))
                        Button(L10n.tryAgain) { Task { await viewModel.reload() } }.buttonStyle(LedgerPrimaryButtonStyle())
                    } else {
                        if viewModel.visibleItems.isEmpty {
                            ContentUnavailableView(L10n.noMatchingHolds, systemImage: "lock.shield",
                                description: Text(viewModel.hasMore ? L10n.loadMoreHoldsOrChooseAnotherStatus : L10n.tryADifferentCurrencyOrStatus))
                        }
                        ForEach(viewModel.visibleItems) { hold in holdCard(hold) }
                        if viewModel.hasMore {
                            Text(L10n.statusFiltersApplyToLoadedHolds).font(.caption).foregroundStyle(theme.secondary)
                            if let error = viewModel.pageErrorMessage { Text(error).font(.footnote).foregroundStyle(theme.error) }
                            Button { Task { await viewModel.loadMore() } } label: {
                                if viewModel.isLoadingMore { ProgressView() } else { Text(L10n.loadMoreHolds) }
                            }
                            .buttonStyle(LedgerPrimaryButtonStyle()).disabled(viewModel.isLoadingMore)
                        }
                    }
                }
                .padding(20)
            }
            .background(theme.background).foregroundStyle(theme.ink)
            .navigationTitle(L10n.escrow)
            .refreshable { await viewModel.reload() }
            .task(id: viewModel.currency) { await viewModel.reload() }
            .sheet(item: $viewModel.pendingRelease) { hold in
                releaseSheet(hold)
            }
        }
    }

    private func holdCard(_ hold: EscrowHold) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text(hold.held.formatted).font(.title3.weight(.semibold)).monospacedDigit()
                Spacer()
                Label(viewModel.isDue(hold) ? L10n.due : hold.state.title,
                      systemImage: hold.state == .released ? "checkmark.circle.fill" : "lock.shield")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(viewModel.isDue(hold) ? theme.warning : theme.accent)
            }
            Text(L10n.shortSettlementReference(String(hold.settlementId.uuidString.prefix(8)))).font(.subheadline)
            LabeledContent(L10n.releaseDate, value: hold.dueAtUtc.formatted(date: .abbreviated, time: .omitted))
                .font(.footnote).foregroundStyle(theme.secondary)
            DisclosureGroup(L10n.holdDetails) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.holdValue(String(hold.id.uuidString)))
                    Text(L10n.settlementIdentifier(String(hold.settlementId.uuidString)))
                    Text(L10n.beneficiaryValue(String(hold.partyId.uuidString)))
                    Text(L10n.dueValueLocalTime(String(hold.dueAtUtc.formatted(date: .abbreviated, time: .shortened))))
                    Text(L10n.releasedAmount(String(hold.released.formatted)))
                }.font(.caption).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
            }.font(.footnote)
            if viewModel.canRelease && viewModel.isDue(hold) {
                Button(L10n.releaseFunds) { viewModel.prepareRelease(hold) }.buttonStyle(LedgerPrimaryButtonStyle())
            }
        }.ledgerCard()
    }

    private func releaseSheet(_ hold: EscrowHold) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Label(viewModel.receipt == nil ? L10n.releaseToPayable : L10n.fundsReleased,
                          systemImage: viewModel.receipt == nil ? "lock.open" : "checkmark.circle.fill")
                        .font(.title2.weight(.semibold)).foregroundStyle(theme.accent)
                    Text(hold.held.formatted).font(.largeTitle.bold()).monospacedDigit()
                    Text(L10n.thisMovesTheFullHeldAmountToTheBeneficiarySPayableBalanceItDoesNotSendAPayout)
                        .foregroundStyle(theme.secondary)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(L10n.settlementIdentifier(String(hold.settlementId.uuidString)))
                        Text(L10n.beneficiaryValue(String(hold.partyId.uuidString)))
                        Text(L10n.holdValue(String(hold.id.uuidString)))
                    }.font(.footnote).textSelection(.enabled).ledgerCard()
                    if let receipt = viewModel.receipt {
                        Text(L10n.releasedAt(String(receipt.releasedAtUtc.formatted())))
                        Text(L10n.journalEntryValue(String(receipt.journalEntryId.uuidString))).font(.footnote).textSelection(.enabled)
                        Button(L10n.done) { viewModel.pendingRelease = nil }.buttonStyle(LedgerPrimaryButtonStyle())
                    } else {
                        Text(L10n.theServerChecksTheReleaseDateAndAccountEligibilityWhenYouConfirm).font(.footnote)
                        if let error = viewModel.releaseError { Text(error).foregroundStyle(theme.error).accessibilityAddTraits(.updatesFrequently) }
                        Button { Task { await viewModel.confirmRelease() } } label: {
                            if viewModel.isReleasing { ProgressView().tint(theme.onAccent) } else { Text(L10n.confirmRelease) }
                        }.buttonStyle(LedgerPrimaryButtonStyle()).disabled(viewModel.isReleasing)
                    }
                }.padding(24)
            }
            .background(theme.background).foregroundStyle(theme.ink)
            .navigationTitle(L10n.escrowRelease).navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.receipt == nil ? L10n.cancel : L10n.close) { viewModel.pendingRelease = nil }
                        .disabled(viewModel.isReleasing)
                }
            }
            .interactiveDismissDisabled(viewModel.isReleasing)
        }
    }
}
