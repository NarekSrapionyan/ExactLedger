import SwiftUI

struct ClearingView: View {
    @Environment(\.ledgerTheme) private var theme
    @State private var viewModel: ClearingViewModel
    let balancesChanged: () -> Void
    init(user: AuthenticatedUser, repository: any ClearingRepositoryProviding, balancesChanged: @escaping () -> Void) {
        self.balancesChanged = balancesChanged
        _viewModel = State(initialValue: ClearingViewModel(user: user, repository: repository, balancesChanged: balancesChanged))
    }
    var body: some View {
        List {
            if viewModel.access.canRun {
                Section(L10n.clearingPrepare) {
                    DatePicker(L10n.clearingUTCDate, selection: $viewModel.businessDate, in: ...Date(), displayedComponents: .date)
                        .environment(\.timeZone, TimeZone(secondsFromGMT: 0)!).disabled(viewModel.isBusy || viewModel.pending != nil)
                    Picker(L10n.currency, selection: $viewModel.currency) { ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag($0) } }
                        .disabled(viewModel.isBusy || viewModel.pending != nil)
                    Button(viewModel.pending == nil ? L10n.clearingPrepare : L10n.clearingRetryPrepare) { Task { await viewModel.prepare() } }.disabled(viewModel.isBusy)
                    if viewModel.pending != nil { Text(L10n.clearingPreparePending).font(.caption) }
                }
                if viewModel.isBusy { ProgressView(L10n.adminBusy) }
                if let error = viewModel.error { Text(error).foregroundStyle(.red); Button(L10n.tryAgain) { Task { await viewModel.load() } }.disabled(viewModel.isBusy) }
                if let message = viewModel.message { Text(message).font(.subheadline) }
                Section(L10n.clearingTitle) {
                    if viewModel.loaded && viewModel.batches.isEmpty { Text(L10n.clearingNoBatches) }
                    ForEach(viewModel.batches) { batch in
                        NavigationLink {
                            ClearingDetailView(id: batch.id, access: viewModel.access, repository: viewModel.repository, balancesChanged: balancesChanged) {
                                Task { await viewModel.load() }
                            }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Text(batch.businessDate + " · " + batch.currency.rawValue).font(.headline)
                                Text(batch.state.title)
                                LabeledContent(L10n.clearingFrozenTotal, value: batch.total.formatted)
                                LabeledContent(L10n.clearingReservations, value: batch.reserved.formatted)
                                LabeledContent(L10n.clearingPayments, value: batch.paid.formatted)
                            }.font(.caption)
                        }
                    }
                    if viewModel.hasMore { Button(L10n.loadMoreRecords) { Task { await viewModel.load(more: true) } }.disabled(viewModel.isBusy) }
                }
            }
        }
        .scrollContentBackground(.hidden).background(theme.background).foregroundStyle(theme.ink)
        .navigationTitle(L10n.clearingTitle)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
    }
}

struct ClearingDetailView: View {
    @Environment(\.ledgerTheme) private var theme
    @State private var viewModel: ClearingDetailViewModel
    @State private var confirmDialog = false
    @State private var mismatchDialog = false
    init(id: UUID, access: ClearingAccess, repository: any ClearingRepositoryProviding, balancesChanged: @escaping () -> Void, batchChanged: @escaping () -> Void) {
        _viewModel = State(initialValue: ClearingDetailViewModel(id: id, access: access, repository: repository,
                                                                 balancesChanged: balancesChanged, batchChanged: batchChanged))
    }
    var body: some View {
        List {
            if let batch = viewModel.batch {
                Section(L10n.clearingStatus) {
                    LabeledContent(L10n.clearingStatus, value: batch.state.title)
                    LabeledContent(L10n.businessDate, value: batch.businessDate)
                    LabeledContent(L10n.batchID, value: batch.id.uuidString).textSelection(.enabled)
                    LabeledContent(L10n.clearingFrozenTotal, value: batch.total.formatted)
                    LabeledContent(L10n.clearingReservations, value: batch.reserved.formatted)
                    LabeledContent(L10n.clearingPayments, value: batch.paid.formatted)
                    LabeledContent(L10n.clearingEntries, value: String(batch.entryCount))
                    LabeledContent(L10n.clearingInstructionCount, value: String(batch.instructions.count))
                    LabeledContent(L10n.clearingCutSequence, value: String(batch.cutSequence))
                    LabeledContent(L10n.clearingCut, value: batch.cutAtUtc.formatted())
                    Text(L10n.clearingExportOnly).font(.caption)
                }
                if let export = batch.export {
                    Section(L10n.clearingExported) {
                        LabeledContent(L10n.clearingExportedAt, value: export.generatedAtUtc.formatted())
                        Text(export.sha256).font(.caption2).textSelection(.enabled)
                    }
                }
                if let confirmation = batch.confirmation {
                    Section(L10n.clearingConfirmed) {
                        LabeledContent(L10n.clearingConfirmedAt, value: confirmation.confirmedAtUtc.formatted())
                        LabeledContent(L10n.clearingPayments, value: confirmation.total.formatted)
                        Text(confirmation.statementSha256).font(.caption2).textSelection(.enabled)
                    }
                }
                Section {
                    Button(L10n.clearingExportPayout) { Task { await viewModel.exportPayout() } }.disabled(viewModel.isBusy)
                    if let artifact = viewModel.payout { CSVArtifactView(artifact: artifact) }
                }
                if viewModel.access.canConfirm && batch.state == .exported {
                    Section(L10n.clearingSynthetic) {
                        Text(L10n.clearingSyntheticHelp).font(.caption)
                        Button(L10n.clearingGenerate) { Task { await viewModel.generateStatement() } }.disabled(viewModel.isBusy || viewModel.confirmationPending)
                        if let statement = viewModel.statement {
                            CSVArtifactView(artifact: statement)
                            DisclosureGroup(L10n.clearingCSVPreview) {
                                Text(String((String(data: statement.data, encoding: .utf8) ?? "").prefix(10000))).font(.caption.monospaced()).textSelection(.enabled)
                            }
                            Button(viewModel.confirmationPending ? L10n.clearingConfirmRetry : L10n.clearingConfirm) { confirmDialog = true }.disabled(viewModel.isBusy)
                        }
                        if viewModel.confirmationPending { Text(L10n.clearingPending).font(.caption) }
                    }
                    if viewModel.statement != nil {
                        Section(L10n.clearingMismatchDemo) {
                            Text(L10n.clearingMismatchDemoHelp).font(.caption)
                            Button(L10n.clearingMismatchDemoSubmit, role: .destructive) { mismatchDialog = true }
                                .disabled(viewModel.isBusy || viewModel.confirmationPending)
                                .accessibilityIdentifier("clearing.mismatchDemo")
                        }
                    }
                }
                Section(L10n.clearingInstructions) {
                    ForEach(batch.instructions) { instruction in
                        VStack(alignment: .leading, spacing: 6) {
                            Text(instruction.reference).font(.headline)
                            Text(instruction.partyId.uuidString).font(.caption).textSelection(.enabled)
                            LabeledContent(batch.state == .confirmed ? L10n.clearingPayments : L10n.clearingReservations, value: instruction.amount.formatted)
                        }
                    }
                }
            }
            if viewModel.isBusy { ProgressView(L10n.adminBusy) }
            if let error = viewModel.error { Text(error).foregroundStyle(.red).textSelection(.enabled) }
            if let message = viewModel.message { Text(message) }
            Button(L10n.clearingReload) { Task { await viewModel.load() } }.disabled(viewModel.isBusy)
        }
        .scrollContentBackground(.hidden).background(theme.background).foregroundStyle(theme.ink)
        .navigationTitle(L10n.clearingTitle)
        .task { await viewModel.load() }.refreshable { await viewModel.load() }
        .confirmationDialog(L10n.clearingConfirmQuestion, isPresented: $confirmDialog, titleVisibility: .visible) {
            Button(L10n.clearingConfirm) { Task { await viewModel.confirm() } }
            Button(L10n.adminCancel, role: .cancel) { }
        } message: { Text(L10n.clearingConfirmExplanation) }
        .confirmationDialog(L10n.clearingMismatchDemoQuestion, isPresented: $mismatchDialog, titleVisibility: .visible) {
            Button(L10n.clearingMismatchDemoSubmit, role: .destructive) { Task { await viewModel.submitMismatchDemo() } }
            Button(L10n.adminCancel, role: .cancel) { }
        } message: { Text(L10n.clearingMismatchDemoHelp) }
    }
}
