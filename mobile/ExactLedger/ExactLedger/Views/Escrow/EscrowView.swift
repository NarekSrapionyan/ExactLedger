import SwiftUI

struct EscrowView: View {
    @State private var viewModel: EscrowViewModel

    init(user: AuthenticatedUser, repository: any EscrowRepositoryProviding) {
        _viewModel = State(initialValue: EscrowViewModel(user: user, repository: repository))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 16) {
                    Text("Track funds held until their release date.")
                        .foregroundStyle(LedgerTheme.secondary)
                    Picker("Currency", selection: $viewModel.currency) {
                        Text("All").tag(Optional<LedgerCurrency>.none)
                        ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag(Optional($0)) }
                    }
                    .pickerStyle(.segmented)
                    HStack {
                        Text("Escrow holds").font(.headline)
                        Spacer()
                        Picker("Status", selection: $viewModel.status) {
                            ForEach(EscrowStatusFilter.allCases) { Text($0.rawValue).tag($0) }
                        }
                        .pickerStyle(.menu)
                    }
                    if !viewModel.canRelease {
                        Label("Your role has read-only access to escrow.", systemImage: "lock")
                            .font(.footnote).foregroundStyle(LedgerTheme.secondary)
                    }
                    if viewModel.isLoading {
                        ProgressView("Loading holds…").frame(maxWidth: .infinity).padding()
                    } else if let error = viewModel.errorMessage {
                        ContentUnavailableView("Unable to load escrow", systemImage: "wifi.exclamationmark", description: Text(error))
                        Button("Try again") { Task { await viewModel.reload() } }.buttonStyle(LedgerPrimaryButtonStyle())
                    } else {
                        if viewModel.visibleItems.isEmpty {
                            ContentUnavailableView("No matching holds", systemImage: "lock.shield",
                                description: Text(viewModel.hasMore ? "Load more holds or choose another status." : "Try a different currency or status."))
                        }
                        ForEach(viewModel.visibleItems) { hold in holdCard(hold) }
                        if viewModel.hasMore {
                            Text("Status filters apply to loaded holds.").font(.caption).foregroundStyle(LedgerTheme.secondary)
                            if let error = viewModel.pageErrorMessage { Text(error).font(.footnote).foregroundStyle(LedgerTheme.error) }
                            Button { Task { await viewModel.loadMore() } } label: {
                                if viewModel.isLoadingMore { ProgressView() } else { Text("Load more holds") }
                            }
                            .buttonStyle(LedgerPrimaryButtonStyle()).disabled(viewModel.isLoadingMore)
                        }
                    }
                }
                .padding(20)
            }
            .background(LedgerTheme.background).foregroundStyle(LedgerTheme.ink)
            .navigationTitle("Escrow")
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
                Label(viewModel.isDue(hold) ? "Due" : hold.state.rawValue,
                      systemImage: hold.state == .released ? "checkmark.circle.fill" : "lock.shield")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(viewModel.isDue(hold) ? Color("LedgerWarning") : LedgerTheme.accent)
            }
            Text("Settlement · \(hold.settlementId.uuidString.prefix(8))…").font(.subheadline)
            LabeledContent("Release date", value: hold.dueAtUtc.formatted(date: .abbreviated, time: .omitted))
                .font(.footnote).foregroundStyle(LedgerTheme.secondary)
            DisclosureGroup("Hold details") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Hold: \(hold.id.uuidString)")
                    Text("Settlement: \(hold.settlementId.uuidString)")
                    Text("Beneficiary: \(hold.partyId.uuidString)")
                    Text("Due: \(hold.dueAtUtc.formatted(date: .abbreviated, time: .shortened)) (local time)")
                    Text("Released: \(hold.released.formatted)")
                }.font(.caption).textSelection(.enabled).frame(maxWidth: .infinity, alignment: .leading).padding(.top, 8)
            }.font(.footnote)
            if viewModel.canRelease && viewModel.isDue(hold) {
                Button("Release funds") { viewModel.prepareRelease(hold) }.buttonStyle(LedgerPrimaryButtonStyle())
            }
        }.ledgerCard()
    }

    private func releaseSheet(_ hold: EscrowHold) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Label(viewModel.receipt == nil ? "Release to payable" : "Funds released",
                          systemImage: viewModel.receipt == nil ? "lock.open" : "checkmark.circle.fill")
                        .font(.title2.weight(.semibold)).foregroundStyle(LedgerTheme.accent)
                    Text(hold.held.formatted).font(.largeTitle.bold()).monospacedDigit()
                    Text("This moves the full held amount to the beneficiary’s payable balance. It does not send a payout.")
                        .foregroundStyle(LedgerTheme.secondary)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Settlement: \(hold.settlementId.uuidString)")
                        Text("Beneficiary: \(hold.partyId.uuidString)")
                        Text("Hold: \(hold.id.uuidString)")
                    }.font(.footnote).textSelection(.enabled).ledgerCard()
                    if let receipt = viewModel.receipt {
                        Text("Released \(receipt.releasedAtUtc.formatted())")
                        Text("Journal entry: \(receipt.journalEntryId.uuidString)").font(.footnote).textSelection(.enabled)
                        Button("Done") { viewModel.pendingRelease = nil }.buttonStyle(LedgerPrimaryButtonStyle())
                    } else {
                        Text("The server checks the release date and account eligibility when you confirm.").font(.footnote)
                        if let error = viewModel.releaseError { Text(error).foregroundStyle(LedgerTheme.error).accessibilityAddTraits(.updatesFrequently) }
                        Button { Task { await viewModel.confirmRelease() } } label: {
                            if viewModel.isReleasing { ProgressView().tint(LedgerTheme.onAccent) } else { Text("Confirm release") }
                        }.buttonStyle(LedgerPrimaryButtonStyle()).disabled(viewModel.isReleasing)
                    }
                }.padding(24)
            }
            .background(LedgerTheme.background).foregroundStyle(LedgerTheme.ink)
            .navigationTitle("Escrow release").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(viewModel.receipt == nil ? "Cancel" : "Close") { viewModel.pendingRelease = nil }
                        .disabled(viewModel.isReleasing)
                }
            }
            .interactiveDismissDisabled(viewModel.isReleasing)
        }
    }
}
