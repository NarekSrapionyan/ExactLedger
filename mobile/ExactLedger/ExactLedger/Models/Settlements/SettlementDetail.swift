import Foundation

/// Separate payloads prevent restricted responses from acquiring full-settlement fields.
enum SettlementDetail: Decodable, Sendable {
    case full(FullSettlementDetail)
    case own(PayeeSettlementDetail)

    private enum CodingKeys: String, CodingKey { case input, snapshot, journalEntryId, clientId, resultHash }
    init(from decoder: Decoder) throws {
        let keys = try decoder.container(keyedBy: CodingKeys.self)
        if keys.contains(.input) {
            self = .full(try FullSettlementDetail(from: decoder))
        } else {
            guard keys.allKeys.isEmpty else { throw APIError.invalidResponse }
            self = .own(try PayeeSettlementDetail(from: decoder))
        }
    }
    var id: UUID { switch self { case .full(let value): value.id; case .own(let value): value.id } }
    var currency: LedgerCurrency { switch self { case .full(let value): value.input.currency; case .own(let value): value.currency } }
}

struct FullSettlementDetail: Decodable, Sendable {
    let id, journalEntryId: UUID
    let postedAtUtc: Date
    let clientId: String
    let input: SettlementInput
    let snapshot: SettlementSnapshot
    let allocations: [SettlementAllocation]
    let trace: [SettlementTraceStep]
    let resultHash: String
}
struct PayeeSettlementDetail: Decodable, Sendable {
    let id: UUID
    let currency: LedgerCurrency
    let allocations: [OwnAllocation]
    let trace: [OwnSettlementTraceStep]
}
struct OwnSettlementTraceStep: Decodable, Sendable {
    let step: String
    let result: MoneyAmount
}
struct SettlementInput: Decodable, Sendable {
    let tradeId: String
    let occurredAt: Date
    let currency: LedgerCurrency
    let gross: MoneyAmount
    let regionCode: String
    let profileId: UUID
    let corporateCode: String
    let beneficiaries: [SettlementBeneficiary]
}
struct SettlementBeneficiary: Decodable, Sendable {
    let lineId: String
    let partyId: UUID
    let kind: String
    let weight, rateUnits: Int64
}
struct SettlementAllocation: Decodable, Sendable {
    let lineId: String
    let partyId: UUID?
    let accountId: UUID
    let component: String
    let amount: MoneyAmount
}
struct SettlementTraceStep: Decodable, Sendable {
    let step: String
    let partyId: UUID?
    let lineId: String?
    let base, result: MoneyAmount
    let rateUnits: Int64?
    let numerator, denominator, roundingMode: String?
    let weight: Int64?
    let quotient, remainder: String?
    let tieBreakOrder: [String]?
}
struct SettlementSnapshot: Decodable, Sendable {
    let profile: StoredProfileVersion
    let rules: [StoredRuleVersion]
    let accounts: [SettlementSnapshotAccount]
    let regionalOutcome: String
    let currencyReferenceVersion, currencyExponent, roundingPolicyVersion, calculationPolicyVersion: Int
}
struct SettlementSnapshotAccount: Decodable, Identifiable, Sendable {
    let id: UUID
    let partyId: UUID?
    let type: String
    let currency: LedgerCurrency
}
struct StoredProfileVersion: Codable, Identifiable, Sendable {
    let id: UUID
    let content: SettlementProfileContent
    let publishedBy: String?
    let publishedAtUtc: Date?
}
struct SettlementProfileContent: Codable, Sendable {
    let profileId: UUID
    let version: Int
    let clientId, corporateCode: String
    let currency: LedgerCurrency
    let commissionRateUnits, processorRateUnits: Int64
    let processorFixed: MoneyAmount
    let processorFloor, processorCap: MoneyAmount?
    let roundingMode: String
    let escrowRateUnits: Int64
    let holdDays: Int
    let commissionAccountId, processorAccountId: UUID
    let effectiveFrom, effectiveTo: Date
    let sourceNote: String
    let isSynthetic: Bool
    let fixtures: [SettlementProfileExample]
}
struct SettlementProfileExample: Codable, Sendable {
    let note: String
    let gross, share, expectedCommission, expectedProcessor, expectedEscrow, expectedPayable: MoneyAmount
}
struct StoredRuleVersion: Codable, Identifiable, Sendable {
    let id: UUID
    let content: SettlementRuleContent
    let publishedBy: String?
    let publishedAtUtc: Date?
}
struct SettlementRuleContent: Codable, Sendable {
    let ruleId: UUID
    let version: Int
    let regionCode, deductionTypeCode, calculationBase: String
    let rateUnits: Int64
    let sequence: Int
    let beneficiaryAccountId: UUID
    let currency: LedgerCurrency
    let roundingMode: String
    let effectiveFrom, effectiveTo: Date
    let sourceNote: String
    let isSynthetic: Bool
    let fixtures: [SettlementRuleExample]
}
struct SettlementRuleExample: Codable, Sendable {
    let note: String
    let gross, expectedDeduction: MoneyAmount
}
