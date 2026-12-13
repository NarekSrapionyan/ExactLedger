import SwiftUI

struct ReportExportView: View {
    @State private var viewModel: ReportExportViewModel
    init(user: AuthenticatedUser, repository: any ReportExportRepositoryProviding) {
        _viewModel = State(initialValue: ReportExportViewModel(user: user, repository: repository))
    }
    private var global: Bool { !Set(viewModel.user.roles).isDisjoint(with: ["FinanceOperator", "Auditor"]) }
    var body: some View {
        Form {
            Section(L10n.clearingFilters) {
                Picker(L10n.report, selection: $viewModel.form.kind) { ForEach(viewModel.allowedKinds) { Text($0.title).tag($0) } }
                Picker(L10n.currency, selection: $viewModel.form.currency) { ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag($0) } }
                if !viewModel.form.kind.ledgerOnly && global { TextField(L10n.clearingParty, text: $viewModel.form.partyID) }
                if viewModel.form.kind != .accountBalances {
                    TextField(L10n.clearingFrom, text: $viewModel.form.from)
                    TextField(L10n.clearingTo, text: $viewModel.form.to)
                    TextField(L10n.clearingBatch, text: $viewModel.form.batchID)
                }
                if [.journalRegister, .trialBalance].contains(viewModel.form.kind) { TextField(L10n.clearingCutSequence, text: $viewModel.form.cutSequence).keyboardType(.numberPad) }
                Text(L10n.clearingReportHelp).font(.caption)
            }.textInputAutocapitalization(.never).autocorrectionDisabled().disabled(viewModel.isBusy)
            Button(L10n.clearingExportReport) { Task { await viewModel.export() } }.disabled(viewModel.isBusy || viewModel.allowedKinds.isEmpty)
            if viewModel.isBusy { ProgressView(L10n.adminBusy) }
            if let error = viewModel.error { Text(error).foregroundStyle(.red).textSelection(.enabled) }
            if let metadata = viewModel.metadata {
                Section(L10n.clearingReportReady) {
                    LabeledContent(L10n.clearingFrozenRows, value: String(metadata.recordCount))
                    LabeledContent(L10n.clearingExportedAt, value: metadata.generatedAtUtc.formatted())
                    Text(metadata.sha256).font(.caption2).textSelection(.enabled)
                    ForEach(Array(metadata.totals.enumerated()), id: \.offset) { _, total in
                        ForEach(total.amounts.keys.sorted(), id: \.self) { column in
                            if let raw = total.amounts[column], let amount = try? MoneyAmount(amount: raw, currency: total.currency) {
                                LabeledContent(ReportKind.label(column), value: amount.formatted)
                            }
                        }
                    }
                    if let artifact = viewModel.artifact { CSVArtifactView(artifact: artifact) }
                    Button(L10n.clearingNewReport) { viewModel.beginNew() }.disabled(viewModel.isBusy)
                }
            }
        }.navigationTitle(L10n.clearingReportExports)
    }
}
