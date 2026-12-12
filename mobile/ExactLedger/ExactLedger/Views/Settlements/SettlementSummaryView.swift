import SwiftUI

/// Displays the authorized fields from a list response; full settlement detail is a separate feature.
struct SettlementSummaryView: View {
    @Environment(\.ledgerTheme) private var theme
    let item: SettlementListItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(item.gross == nil ? L10n.yourSettlement : L10n.grossSettlement).font(theme.headline)
                    if let gross = item.gross {
                        Text(gross.formatted).font(.largeTitle.bold()).monospacedDigit().foregroundStyle(theme.accent)
                    }
                    Text(L10n.postedValue(String(item.postedAtUtc.formatted(date: .complete, time: .shortened))))
                        .font(.subheadline).foregroundStyle(theme.secondary)
                }.ledgerCard()
                VStack(alignment: .leading, spacing: 16) {
                    field(L10n.settlementID, item.id.uuidString)
                    if let reference = item.tradeId { field(L10n.tradeReference, reference) }
                    if let client = item.clientId { field(L10n.client, client) }
                    field(L10n.currency, item.currency.rawValue)
                }.ledgerCard()
                if let allocations = item.allocations {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(L10n.yourPermittedAllocations).font(theme.headline)
                        ForEach(Array(allocations.enumerated()), id: \.offset) { _, allocation in
                            field(L10n.displayValue(allocation.component), allocation.amount.formatted)
                        }
                        Text(L10n.onlyTheAllocationsReturnedForYourAccountAreShown)
                            .font(.caption).foregroundStyle(theme.secondary)
                    }.ledgerCard()
                }
            }.padding(16).frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
        .background(theme.background).foregroundStyle(theme.ink)
        .navigationTitle(L10n.settlementSummary)
    }

    private func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.caption).foregroundStyle(theme.secondary)
            Text(value).font(.body.monospacedDigit()).textSelection(.enabled)
        }
    }
}
