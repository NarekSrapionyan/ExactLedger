import SwiftUI

struct SettlementTraceView: View {
    @Environment(\.ledgerTheme) private var theme
    @Bindable var viewModel: SettlementDetailViewModel
    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                if viewModel.isLoadingTrace { ProgressView(L10n.loadingTrace).frame(maxWidth: .infinity) }
                else if let error = viewModel.traceError {
                    ContentUnavailableView(L10n.unableToLoadTrace, systemImage: "exclamationmark.circle", description: Text(error))
                    Button(L10n.tryAgain) { Task { await viewModel.loadTrace() } }.buttonStyle(LedgerPrimaryButtonStyle())
                } else if let trace = viewModel.traceDetail {
                    switch trace {
                    case .own(let own):
                        Text(L10n.ownTraceExplanation).font(.subheadline).foregroundStyle(theme.secondary)
                        if own.trace.isEmpty { Text(L10n.noTraceSteps) }
                        ForEach(Array(own.trace.enumerated()), id: \.offset) { _, row in
                            VStack(alignment: .leading, spacing: 10) {
                                DetailField(label: L10n.step, value: row.step, isHeader: true)
                                DetailField(label: L10n.result, value: row.result.formatted)
                            }.ledgerCard()
                        }
                    case .full(let full):
                        Text(L10n.traceExplanation).font(.caption).foregroundStyle(theme.secondary)
                        if full.trace.isEmpty { Text(L10n.noTraceSteps) }
                        ForEach(Array(full.trace.enumerated()), id: \.offset) { _, row in
                            VStack(alignment: .leading, spacing: 10) {
                                DetailField(label: L10n.step, value: row.step, isHeader: true)
                                DetailField(label: L10n.calculationBase, value: row.base.formatted)
                                DetailField(label: L10n.result, value: row.result.formatted)
                                if let party = row.partyId { DetailField(label: L10n.beneficiaryID, value: party.uuidString) }
                                if let line = row.lineId { DetailField(label: L10n.lineID, value: line) }
                                if let rate = row.rateUnits { DetailField(label: L10n.rateUnits, value: String(rate)) }
                                if let mode = row.roundingMode { DetailField(label: L10n.roundingMode, value: mode) }
                                if let value = row.numerator { DetailField(label: L10n.numerator, value: value) }
                                if let value = row.denominator { DetailField(label: L10n.denominator, value: value) }
                                if let value = row.weight { DetailField(label: L10n.weight, value: String(value)) }
                                if let value = row.quotient { DetailField(label: L10n.quotient, value: value) }
                                if let value = row.remainder { DetailField(label: L10n.remainder, value: value) }
                                if let order = row.tieBreakOrder {
                                    Text(L10n.tieBreakOrder).font(theme.headline).accessibilityAddTraits(.isHeader)
                                    ForEach(Array(order.enumerated()), id: \.offset) { index, line in
                                        LabeledContent(String(index + 1), value: line).textSelection(.enabled)
                                    }
                                }
                            }.ledgerCard()
                        }
                    }
                }
            }.padding(16).frame(maxWidth: 600).frame(maxWidth: .infinity)
        }.background(theme.background).foregroundStyle(theme.ink)
            .navigationTitle(L10n.calculationTrace).navigationBarTitleDisplayMode(.inline)
            .task { if viewModel.traceDetail == nil { await viewModel.loadTrace() } }
            .refreshable { await viewModel.loadTrace() }
    }
}
