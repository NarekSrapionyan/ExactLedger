import SwiftUI

struct SettlementSummaryView: View {
    @Environment(\.ledgerTheme) private var theme
    @State private var viewModel: SettlementDetailViewModel
    init(item: SettlementListItem, user: AuthenticatedUser, repository: any SettlementDetailRepositoryProviding) {
        _viewModel = State(initialValue: SettlementDetailViewModel(item: item, user: user, repository: repository))
    }
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if viewModel.isLoading { ProgressView(L10n.loadingSettlementDetails).frame(maxWidth: .infinity) }
                else if let error = viewModel.errorMessage {
                    ContentUnavailableView(L10n.unableToLoadSettlement, systemImage: "exclamationmark.circle", description: Text(error))
                    Button(L10n.tryAgain) { Task { await viewModel.load() } }.buttonStyle(LedgerPrimaryButtonStyle())
                } else if let detail = viewModel.detail {
                    switch detail {
                    case .full(let full): fullDetails(full)
                    case .own(let own): ownDetails(own)
                    }
                    NavigationLink {
                        SettlementTraceView(viewModel: viewModel)
                    } label: { Label(L10n.calculationTrace, systemImage: "list.number") }
                        .buttonStyle(LedgerPrimaryButtonStyle())
                }
            }.padding(16).frame(maxWidth: 600).frame(maxWidth: .infinity)
        }
        .background(theme.background).foregroundStyle(theme.ink)
        .navigationTitle(L10n.settlementDetails).navigationBarTitleDisplayMode(.inline)
        .task { if viewModel.detail == nil { await viewModel.load() } }
        .refreshable { await viewModel.load() }
    }

    @ViewBuilder private func fullDetails(_ full: FullSettlementDetail) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 12) {
                Text(L10n.grossSettlement).font(theme.headline)
                Text(full.input.gross.formatted).font(.largeTitle.bold()).monospacedDigit().foregroundStyle(theme.accent)
            }.accessibilityElement(children: .combine).accessibilityAddTraits(.isHeader)
            DetailField(label: L10n.tradeReference, value: full.input.tradeId)
            DetailField(label: L10n.settlementID, value: full.id.uuidString)
            DetailField(label: L10n.client, value: full.clientId)
            DetailField(label: L10n.postedAt, value: full.postedAtUtc.formatted())
            DetailField(label: L10n.occurredAt, value: full.input.occurredAt.formatted())
            DetailField(label: L10n.region, value: full.input.regionCode)
            DetailField(label: L10n.corporateCode, value: full.input.corporateCode)
        }.ledgerCard()
        VStack(alignment: .leading, spacing: 16) {
            Text(L10n.allocations).font(theme.headline).accessibilityAddTraits(.isHeader)
            Text(L10n.allocationBreakdownExplanation).font(.caption).foregroundStyle(theme.secondary)
            ForEach(viewModel.allocationGroups) { group in
                VStack(alignment: .leading, spacing: 10) {
                    DetailField(label: L10n.lineID, value: group.lineId)
                    if let party = group.partyId { DetailField(label: L10n.beneficiaryID, value: party.uuidString) }
                    ForEach(Array(group.items.enumerated()), id: \.offset) { _, allocation in
                        VStack(alignment: .leading, spacing: 5) {
                            LabeledContent(L10n.displayValue(allocation.component), value: allocation.amount.formatted).monospacedDigit()
                            DetailField(label: L10n.accountID, value: allocation.accountId.uuidString)
                        }.padding(.leading, 12)
                    }
                }
                Divider()
            }
        }.ledgerCard()
        DisclosureGroup(L10n.storedConfiguration) { SettlementConfigurationView(snapshot: full.snapshot) }.ledgerCard()
        DisclosureGroup(L10n.storedBeneficiaryInputs) {
            ForEach(Array(full.input.beneficiaries.enumerated()), id: \.offset) { _, beneficiary in
                VStack(alignment: .leading, spacing: 8) {
                    DetailField(label: L10n.lineID, value: beneficiary.lineId)
                    DetailField(label: L10n.beneficiaryID, value: beneficiary.partyId.uuidString)
                    DetailField(label: L10n.beneficiaryKind, value: beneficiary.kind)
                    DetailField(label: L10n.weight, value: String(beneficiary.weight))
                    DetailField(label: L10n.rateUnits, value: String(beneficiary.rateUnits))
                }.padding(.vertical, 8)
            }
            Text(L10n.rateUnitsExplanation).font(.caption)
        }.ledgerCard()
        VStack(alignment: .leading, spacing: 12) {
            Text(L10n.storedVerification).font(theme.headline).accessibilityAddTraits(.isHeader)
            DetailField(label: L10n.journalEntryID, value: full.journalEntryId.uuidString)
            DetailField(label: L10n.resultHash, value: full.resultHash)
            Text(L10n.storedHashExplanation).font(.caption).foregroundStyle(theme.secondary)
        }.ledgerCard()
    }
    private func ownDetails(_ own: PayeeSettlementDetail) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(L10n.yourSettlement).font(theme.headline).accessibilityAddTraits(.isHeader)
            DetailField(label: L10n.settlementID, value: own.id.uuidString)
            DetailField(label: L10n.currency, value: own.currency.rawValue)
            Text(L10n.onlyTheAllocationsReturnedForYourAccountAreShown).font(.subheadline).foregroundStyle(theme.secondary)
            ForEach(Array(own.allocations.enumerated()), id: \.offset) { _, allocation in
                LabeledContent(L10n.displayValue(allocation.component), value: allocation.amount.formatted).monospacedDigit()
            }
        }.ledgerCard()
    }
}

struct DetailField: View {
    @Environment(\.ledgerTheme) private var theme
    let label: String
    let value: String
    var isHeader = false
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label).font(.caption).foregroundStyle(theme.secondary)
            Text(value).font(.body.monospacedDigit()).textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isHeader ? .isHeader : [])
    }
}
