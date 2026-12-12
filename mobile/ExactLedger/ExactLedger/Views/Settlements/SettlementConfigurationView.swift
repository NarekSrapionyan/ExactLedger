import SwiftUI

struct SettlementConfigurationView: View {
    @Environment(\.ledgerTheme) private var theme
    let snapshot: SettlementSnapshot
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(L10n.storedConfigurationExplanation).font(.caption).foregroundStyle(theme.secondary)
            DetailField(label: L10n.regionalOutcome, value: snapshot.regionalOutcome)
            DetailField(label: L10n.currencyReferenceVersion, value: String(snapshot.currencyReferenceVersion))
            DetailField(label: L10n.currencyExponent, value: String(snapshot.currencyExponent))
            DetailField(label: L10n.roundingPolicyVersion, value: String(snapshot.roundingPolicyVersion))
            DetailField(label: L10n.calculationPolicyVersion, value: String(snapshot.calculationPolicyVersion))
            DisclosureGroup(L10n.feeProfile) { profile }
            Text(L10n.regionalRules).font(theme.headline).accessibilityAddTraits(.isHeader)
            if snapshot.rules.isEmpty { Text(L10n.noStoredRegionalRules).font(.subheadline) }
            ForEach(snapshot.rules) { rule in
                DisclosureGroup(rule.content.deductionTypeCode) { ruleDetails(rule) }
            }
            DisclosureGroup(L10n.accountMappings) {
                ForEach(snapshot.accounts) { account in
                    VStack(alignment: .leading, spacing: 8) {
                        DetailField(label: L10n.accountID, value: account.id.uuidString)
                        DetailField(label: L10n.accountType, value: L10n.displayValue(account.type))
                        DetailField(label: L10n.currency, value: account.currency.rawValue)
                        if let party = account.partyId { DetailField(label: L10n.beneficiaryID, value: party.uuidString) }
                        Divider()
                    }.padding(.top, 8)
                }
            }
        }.padding(.top, 12)
    }
    private var profile: some View {
        let p = snapshot.profile.content
        return VStack(alignment: .leading, spacing: 10) {
            DetailField(label: L10n.versionRecordID, value: snapshot.profile.id.uuidString)
            DetailField(label: L10n.profileID, value: p.profileId.uuidString)
            DetailField(label: L10n.version, value: String(p.version))
            DetailField(label: L10n.client, value: p.clientId)
            DetailField(label: L10n.corporateCode, value: p.corporateCode)
            DetailField(label: L10n.currency, value: p.currency.rawValue)
            DetailField(label: L10n.commissionRateUnits, value: String(p.commissionRateUnits))
            DetailField(label: L10n.processorRateUnits, value: String(p.processorRateUnits))
            DetailField(label: L10n.processorFixed, value: p.processorFixed.formatted)
            DetailField(label: L10n.processorFloor, value: p.processorFloor?.formatted ?? L10n.notSet)
            DetailField(label: L10n.processorCap, value: p.processorCap?.formatted ?? L10n.notSet)
            DetailField(label: L10n.escrowRateUnits, value: String(p.escrowRateUnits))
            DetailField(label: L10n.holdDays, value: String(p.holdDays))
            DetailField(label: L10n.roundingMode, value: p.roundingMode)
            DetailField(label: L10n.commissionAccountID, value: p.commissionAccountId.uuidString)
            DetailField(label: L10n.processorAccountID, value: p.processorAccountId.uuidString)
            metadata(from: p.effectiveFrom, to: p.effectiveTo, note: p.sourceNote, synthetic: p.isSynthetic,
                     publisher: snapshot.profile.publishedBy, publishedAt: snapshot.profile.publishedAtUtc)
            Text(L10n.rateUnitsExplanation).font(.caption)
        }.padding(.top, 10)
    }
    private func ruleDetails(_ rule: StoredRuleVersion) -> some View {
        let r = rule.content
        return VStack(alignment: .leading, spacing: 10) {
            DetailField(label: L10n.versionRecordID, value: rule.id.uuidString)
            DetailField(label: L10n.ruleID, value: r.ruleId.uuidString)
            DetailField(label: L10n.version, value: String(r.version))
            DetailField(label: L10n.sequence, value: String(r.sequence))
            DetailField(label: L10n.region, value: r.regionCode)
            DetailField(label: L10n.currency, value: r.currency.rawValue)
            DetailField(label: L10n.calculationBase, value: r.calculationBase)
            DetailField(label: L10n.rateUnits, value: String(r.rateUnits))
            DetailField(label: L10n.roundingMode, value: r.roundingMode)
            DetailField(label: L10n.beneficiaryAccountID, value: r.beneficiaryAccountId.uuidString)
            metadata(from: r.effectiveFrom, to: r.effectiveTo, note: r.sourceNote, synthetic: r.isSynthetic,
                     publisher: rule.publishedBy, publishedAt: rule.publishedAtUtc)
        }.padding(.top, 10)
    }
    @ViewBuilder private func metadata(from: Date, to: Date, note: String, synthetic: Bool, publisher: String?, publishedAt: Date?) -> some View {
        DetailField(label: L10n.effectiveFrom, value: from.formatted())
        DetailField(label: L10n.effectiveUntilExclusive, value: to.formatted())
        DetailField(label: L10n.sourceNote, value: note)
        DetailField(label: L10n.syntheticConfiguration, value: synthetic ? L10n.yes : L10n.no)
        if let publisher { DetailField(label: L10n.publishedBy, value: publisher) }
        if let publishedAt { DetailField(label: L10n.publishedAt, value: publishedAt.formatted()) }
    }
}
