import Foundation

enum ConfigurationField: String, CaseIterable, Identifiable {
    case regionCode, deductionTypeCode, rateUnits, sequence, beneficiaryAccountId, clientId, corporateCode, commissionRateUnits, processorRateUnits, processorFixed, processorFloor, processorCap, escrowRateUnits, holdDays, commissionAccountId, processorAccountId, sourceNote, note, gross, share, expectedDeduction, expectedCommission, expectedProcessor, expectedEscrow, expectedPayable
    var id: String { rawValue }
    var title: String {
        switch self {
        case .regionCode: L10n.adminFieldRegionCode
        case .deductionTypeCode: L10n.adminFieldDeductionTypeCode
        case .rateUnits: L10n.adminFieldRateUnits
        case .sequence: L10n.adminFieldSequence
        case .beneficiaryAccountId: L10n.adminFieldBeneficiaryAccountId
        case .clientId: L10n.adminFieldClientId
        case .corporateCode: L10n.adminFieldCorporateCode
        case .commissionRateUnits: L10n.adminFieldCommissionRateUnits
        case .processorRateUnits: L10n.adminFieldProcessorRateUnits
        case .processorFixed: L10n.adminFieldProcessorFixed
        case .processorFloor: L10n.adminFieldProcessorFloor
        case .processorCap: L10n.adminFieldProcessorCap
        case .escrowRateUnits: L10n.adminFieldEscrowRateUnits
        case .holdDays: L10n.adminFieldHoldDays
        case .commissionAccountId: L10n.adminFieldCommissionAccountId
        case .processorAccountId: L10n.adminFieldProcessorAccountId
        case .sourceNote: L10n.adminFieldSourceNote
        case .note: L10n.adminFieldNote
        case .gross: L10n.adminFieldGross
        case .share: L10n.adminFieldShare
        case .expectedDeduction: L10n.adminFieldExpectedDeduction
        case .expectedCommission: L10n.adminFieldExpectedCommission
        case .expectedProcessor: L10n.adminFieldExpectedProcessor
        case .expectedEscrow: L10n.adminFieldExpectedEscrow
        case .expectedPayable: L10n.adminFieldExpectedPayable
        }
    }
    var isAccount: Bool { [.beneficiaryAccountId, .commissionAccountId, .processorAccountId].contains(self) }
}
struct ConfigurationFixtureDraft: Identifiable {
    let id = UUID()
    var values: [ConfigurationField: String] = [:]
}
struct ConfigurationDraft {
    let kind: ConfigurationKind
    var stableID = UUID()
    var version = 1
    var currency: LedgerCurrency = .usd
    var roundingMode = "HalfEven"
    var effectiveFrom = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970))
    var effectiveTo = Date(timeIntervalSince1970: floor(Date().timeIntervalSince1970) + 86400 * 365)
    var isSynthetic = true
    var values: [ConfigurationField: String] = [:]
    var fixtures = [ConfigurationFixtureDraft()]
    var fields: [ConfigurationField] {
        kind == .rule ? [.regionCode, .deductionTypeCode, .rateUnits, .sequence, .beneficiaryAccountId, .sourceNote] :
        [.clientId, .corporateCode, .commissionRateUnits, .processorRateUnits, .processorFixed, .processorFloor, .processorCap, .escrowRateUnits, .holdDays, .commissionAccountId, .processorAccountId, .sourceNote]
    }
    var fixtureFields: [ConfigurationField] {
        kind == .rule ? [.note, .gross, .expectedDeduction] : [.note, .gross, .share, .expectedCommission, .expectedProcessor, .expectedEscrow, .expectedPayable]
    }
    init(kind: ConfigurationKind) { self.kind = kind }
    init(version record: ConfigurationVersion) {
        self.init(kind: record.kind)
        stableID = record.stableID; version = record.number
        effectiveFrom = record.start; effectiveTo = record.end
        switch record {
        case .rule(let record):
            let c = record.content
            currency = c.currency; roundingMode = c.roundingMode; isSynthetic = c.isSynthetic
            values[.regionCode] = c.regionCode
            values[.deductionTypeCode] = c.deductionTypeCode
            values[.rateUnits] = String(c.rateUnits)
            values[.sequence] = String(c.sequence)
            values[.beneficiaryAccountId] = c.beneficiaryAccountId.uuidString
            values[.sourceNote] = c.sourceNote
            fixtures = c.fixtures.map { f in ConfigurationFixtureDraft(values: [.note: f.note, .gross: f.gross.amount, .expectedDeduction: f.expectedDeduction.amount]) }
        case .profile(let record):
            let c = record.content
            currency = c.currency; roundingMode = c.roundingMode; isSynthetic = c.isSynthetic
            values[.clientId] = c.clientId
            values[.corporateCode] = c.corporateCode
            values[.commissionRateUnits] = String(c.commissionRateUnits)
            values[.processorRateUnits] = String(c.processorRateUnits)
            values[.processorFixed] = c.processorFixed.amount
            values[.processorFloor] = c.processorFloor?.amount ?? ""
            values[.processorCap] = c.processorCap?.amount ?? ""
            values[.escrowRateUnits] = String(c.escrowRateUnits)
            values[.holdDays] = String(c.holdDays)
            values[.commissionAccountId] = c.commissionAccountId.uuidString
            values[.processorAccountId] = c.processorAccountId.uuidString
            values[.sourceNote] = c.sourceNote
            fixtures = c.fixtures.map { f in ConfigurationFixtureDraft(values: [.note: f.note, .gross: f.gross.amount, .share: f.share.amount, .expectedCommission: f.expectedCommission.amount, .expectedProcessor: f.expectedProcessor.amount, .expectedEscrow: f.expectedEscrow.amount, .expectedPayable: f.expectedPayable.amount]) }
        }
    }
    func text(_ field: ConfigurationField, in values: [ConfigurationField: String]? = nil) throws -> String {
        let value = (values ?? self.values)[field, default: ""].trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw ConfigurationFormError.invalid(field.title) }
        return value
    }
    func integer(_ field: ConfigurationField, range: ClosedRange<Int64>) throws -> Int64 {
        guard let value = Int64(try text(field)), range.contains(value) else { throw ConfigurationFormError.invalid(field.title) }
        return value
    }
    func account(_ field: ConfigurationField) throws -> UUID {
        guard let id = UUID(uuidString: try text(field)), id != UUID(uuidString: "00000000-0000-0000-0000-000000000000") else { throw ConfigurationFormError.invalid(field.title) }
        return id
    }
    func money(_ field: ConfigurationField, in values: [ConfigurationField: String]? = nil) throws -> MoneyAmount {
        let raw = try text(field, in: values)
        let parts = raw.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2, !parts[0].isEmpty, parts.allSatisfy({ $0.allSatisfy({ $0 >= "0" && $0 <= "9" }) }),
              parts.count == 1 || (currency.precision > 0 && !parts[1].isEmpty && parts[1].count <= currency.precision) else { throw ConfigurationFormError.invalid(field.title) }
        let whole = String(parts[0].drop(while: { $0 == "0" }))
        let fraction = parts.count == 2 ? String(parts[1]) : ""
        let canonical = (whole.isEmpty ? "0" : whole) + (currency.precision == 0 ? "" : "." + fraction + String(repeating: "0", count: currency.precision - fraction.count))
        guard let minor = Int64(canonical.replacingOccurrences(of: ".", with: "")), minor <= 99_999_999_999,
              field != .gross || minor > 0 else { throw ConfigurationFormError.invalid(field.title) }
        return try MoneyAmount(amount: canonical, currency: currency)
    }
    private func optionalMoney(_ field: ConfigurationField) throws -> MoneyAmount? {
        if values[field, default: ""].trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return nil }
        return try money(field)
    }
    func check() throws {
        guard effectiveFrom < effectiveTo, version > 0 else { throw ConfigurationFormError.interval }
        guard (1...100).contains(fixtures.count) else { throw ConfigurationFormError.invalid(L10n.adminFixtures) }
    }
    func ruleContent() throws -> SettlementRuleContent {
        try check()
        return try SettlementRuleContent(ruleId: stableID, version: version, regionCode: text(.regionCode), deductionTypeCode: text(.deductionTypeCode), calculationBase: "Gross", rateUnits: integer(.rateUnits, range: 0...100_000_000), sequence: Int(integer(.sequence, range: 1...1000)), beneficiaryAccountId: account(.beneficiaryAccountId), currency: currency, roundingMode: roundingMode, effectiveFrom: effectiveFrom, effectiveTo: effectiveTo, sourceNote: text(.sourceNote), isSynthetic: isSynthetic, fixtures: fixtures.map { f in
            try SettlementRuleExample(note: text(.note, in: f.values), gross: money(.gross, in: f.values), expectedDeduction: money(.expectedDeduction, in: f.values))
        })
    }
    func profileContent() throws -> SettlementProfileContent {
        try check()
        let floor = try optionalMoney(.processorFloor), cap = try optionalMoney(.processorCap)
        if let floor, let cap,
           let a = Int64(floor.amount.replacingOccurrences(of: ".", with: "")),
           let b = Int64(cap.amount.replacingOccurrences(of: ".", with: "")), a > b {
            throw ConfigurationFormError.invalid(ConfigurationField.processorFloor.title)
        }
        return try SettlementProfileContent(profileId: stableID, version: version, clientId: text(.clientId), corporateCode: text(.corporateCode), currency: currency, commissionRateUnits: integer(.commissionRateUnits, range: 0...100_000_000), processorRateUnits: integer(.processorRateUnits, range: 0...100_000_000), processorFixed: money(.processorFixed), processorFloor: floor, processorCap: cap, roundingMode: roundingMode, escrowRateUnits: integer(.escrowRateUnits, range: 0...100_000_000), holdDays: Int(integer(.holdDays, range: 0...30)), commissionAccountId: account(.commissionAccountId), processorAccountId: account(.processorAccountId), effectiveFrom: effectiveFrom, effectiveTo: effectiveTo, sourceNote: text(.sourceNote), isSynthetic: isSynthetic, fixtures: fixtures.map { f in
            try SettlementProfileExample(note: text(.note, in: f.values), gross: money(.gross, in: f.values), share: money(.share, in: f.values), expectedCommission: money(.expectedCommission, in: f.values), expectedProcessor: money(.expectedProcessor, in: f.values), expectedEscrow: money(.expectedEscrow, in: f.values), expectedPayable: money(.expectedPayable, in: f.values))
        })
    }
}
