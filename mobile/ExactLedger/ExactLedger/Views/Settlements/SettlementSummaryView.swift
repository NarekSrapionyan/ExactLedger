import SwiftUI

/// Displays the authorized fields from a list response; full settlement detail is a separate feature.
struct SettlementSummaryView: View {
    let item: SettlementListItem

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(item.gross == nil ? "Your settlement" : "Gross settlement").font(.headline)
                    if let gross = item.gross {
                        Text(gross.formatted).font(.largeTitle.bold()).monospacedDigit().foregroundStyle(LedgerTheme.accent)
                    }
                    Text("Posted \(item.postedAtUtc.formatted(date: .complete, time: .shortened))")
                        .font(.subheadline).foregroundStyle(LedgerTheme.secondary)
                }.ledgerCard()
                VStack(alignment: .leading, spacing: 16) {
                    field("Settlement ID", item.id.uuidString)
                    if let reference = item.tradeId { field("Trade reference", reference) }
                    if let client = item.clientId { field("Client", client) }
                    field("Currency", item.currency.rawValue)
                }.ledgerCard()
                if let allocations = item.allocations {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Your permitted allocations").font(.headline)
                        ForEach(Array(allocations.enumerated()), id: \.offset) { _, allocation in
                            field(allocation.component, allocation.amount.formatted)
                        }
                        Text("Only the allocations returned for your account are shown.")
                            .font(.caption).foregroundStyle(LedgerTheme.secondary)
                    }.ledgerCard()
                }
            }.padding(16).frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
        .background(LedgerTheme.background).foregroundStyle(LedgerTheme.ink)
        .navigationTitle("Settlement summary")
    }

    private func field(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label).font(.caption).foregroundStyle(LedgerTheme.secondary)
            Text(value).font(.body.monospacedDigit()).textSelection(.enabled)
        }
    }
}
