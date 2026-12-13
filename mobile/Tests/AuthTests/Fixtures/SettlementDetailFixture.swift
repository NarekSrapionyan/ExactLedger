import Foundation
@testable import AuthTestSupport

@MainActor enum SettlementDetailFixture {
    static let id = UUID(uuidString: "10000000-0000-0000-0000-000000000001")!
    static let party = UUID(uuidString: "10000000-0000-0000-0000-000000000002")!
    static let full = Data(#"""
{
  "id": "10000000-0000-0000-0000-000000000001",
  "journalEntryId": "10000000-0000-0000-0000-000000000005",
  "postedAtUtc": "2026-06-01T09:30:00.123456Z",
  "clientId": "client-a",
  "input": {
    "tradeId": "TRADE-123",
    "occurredAt": "2026-06-01T09:00:00Z",
    "currency": "USD",
    "gross": {
      "amount": "250.00",
      "currency": "USD"
    },
    "regionCode": "REGION",
    "profileId": "10000000-0000-0000-0000-000000000003",
    "corporateCode": "CORP",
    "beneficiaries": [
      {
        "lineId": "seller",
        "partyId": "10000000-0000-0000-0000-000000000002",
        "kind": "Weight",
        "weight": 1000000000,
        "rateUnits": 0
      }
    ]
  },
  "snapshot": {
    "profile": {
      "id": "10000000-0000-0000-0000-000000000013",
      "content": {
        "effectiveFrom": "2026-01-01T00:00:00Z",
        "effectiveTo": "2027-01-01T00:00:00Z",
        "sourceNote": "Synthetic mobile contract fixture",
        "isSynthetic": true,
        "fixtures": [],
        "profileId": "10000000-0000-0000-0000-000000000003",
        "version": 4,
        "clientId": "client-a",
        "corporateCode": "CORP",
        "currency": "USD",
        "commissionRateUnits": 12000000,
        "processorRateUnits": 3000000,
        "processorFixed": {
          "amount": "0.05",
          "currency": "USD"
        },
        "processorFloor": null,
        "processorCap": {
          "amount": "20.00",
          "currency": "USD"
        },
        "roundingMode": "HalfEven",
        "escrowRateUnits": 10000000,
        "holdDays": 14,
        "commissionAccountId": "10000000-0000-0000-0000-000000000008",
        "processorAccountId": "10000000-0000-0000-0000-000000000009"
      },
      "publishedBy": "admin",
      "publishedAtUtc": "2026-01-01T00:00:00Z"
    },
    "rules": [
      {
        "id": "10000000-0000-0000-0000-000000000014",
        "content": {
          "effectiveFrom": "2026-01-01T00:00:00Z",
          "effectiveTo": "2027-01-01T00:00:00Z",
          "sourceNote": "Synthetic mobile contract fixture",
          "isSynthetic": true,
          "fixtures": [],
          "ruleId": "10000000-0000-0000-0000-000000000004",
          "version": 2,
          "regionCode": "REGION",
          "deductionTypeCode": "TAX",
          "calculationBase": "Gross",
          "rateUnits": 1000000,
          "sequence": 1,
          "beneficiaryAccountId": "10000000-0000-0000-0000-000000000010",
          "currency": "USD",
          "roundingMode": "HalfEven"
        },
        "publishedBy": null,
        "publishedAtUtc": null
      }
    ],
    "accounts": [
      {
        "id": "10000000-0000-0000-0000-000000000010",
        "partyId": "10000000-0000-0000-0000-000000000030",
        "type": "Payable",
        "currency": "USD"
      },
      {
        "id": "10000000-0000-0000-0000-000000000009",
        "partyId": "10000000-0000-0000-0000-000000000029",
        "type": "Payable",
        "currency": "USD"
      },
      {
        "id": "10000000-0000-0000-0000-000000000008",
        "partyId": "10000000-0000-0000-0000-000000000028",
        "type": "Payable",
        "currency": "USD"
      },
      {
        "id": "10000000-0000-0000-0000-000000000006",
        "partyId": "10000000-0000-0000-0000-000000000002",
        "type": "Payable",
        "currency": "USD"
      },
      {
        "id": "10000000-0000-0000-0000-000000000007",
        "partyId": "10000000-0000-0000-0000-000000000002",
        "type": "Escrow",
        "currency": "USD"
      }
    ],
    "regionalOutcome": "Applied",
    "currencyReferenceVersion": 1,
    "currencyExponent": 2,
    "roundingPolicyVersion": 1,
    "calculationPolicyVersion": 1
  },
  "allocations": [
    {
      "lineId": "rule:10000000-0000-0000-0000-000000000004",
      "partyId": "10000000-0000-0000-0000-000000000030",
      "accountId": "10000000-0000-0000-0000-000000000010",
      "component": "Regional",
      "amount": {
        "amount": "2.50",
        "currency": "USD"
      }
    },
    {
      "lineId": "processor",
      "partyId": "10000000-0000-0000-0000-000000000029",
      "accountId": "10000000-0000-0000-0000-000000000009",
      "component": "Processor",
      "amount": {
        "amount": "7.55",
        "currency": "USD"
      }
    },
    {
      "lineId": "commission",
      "partyId": "10000000-0000-0000-0000-000000000028",
      "accountId": "10000000-0000-0000-0000-000000000008",
      "component": "Commission",
      "amount": {
        "amount": "30.00",
        "currency": "USD"
      }
    },
    {
      "lineId": "seller",
      "partyId": "10000000-0000-0000-0000-000000000002",
      "accountId": "10000000-0000-0000-0000-000000000006",
      "component": "Payable",
      "amount": {
        "amount": "188.95",
        "currency": "USD"
      }
    },
    {
      "lineId": "seller",
      "partyId": "10000000-0000-0000-0000-000000000002",
      "accountId": "10000000-0000-0000-0000-000000000007",
      "component": "Escrow",
      "amount": {
        "amount": "21.00",
        "currency": "USD"
      }
    }
  ],
  "trace": [
    {
      "step": "pool.weight",
      "partyId": "10000000-0000-0000-0000-000000000002",
      "lineId": "seller",
      "base": {
        "amount": "209.95",
        "currency": "USD"
      },
      "result": {
        "amount": "209.95",
        "currency": "USD"
      },
      "rateUnits": null,
      "numerator": "2099500000000000000000000000000000000000000",
      "denominator": "100000000000000000000000000000000000000",
      "roundingMode": null,
      "weight": 1000000000,
      "quotient": "20995",
      "remainder": "0",
      "tieBreakOrder": [
        "seller",
        "other"
      ]
    }
  ],
  "resultHash": "abc123storedhash"
}
"""#.utf8)
    static let own = Data(#"""
{
  "id": "10000000-0000-0000-0000-000000000001",
  "currency": "USD",
  "allocations": [
    {
      "component": "Payable",
      "amount": {
        "amount": "188.95",
        "currency": "USD"
      }
    },
    {
      "component": "Escrow",
      "amount": {
        "amount": "21.00",
        "currency": "USD"
      }
    }
  ],
  "trace": [
    {
      "step": "payable",
      "result": {
        "amount": "188.95",
        "currency": "USD"
      }
    },
    {
      "step": "escrow",
      "result": {
        "amount": "21.00",
        "currency": "USD"
      }
    }
  ]
}
"""#.utf8)
    static func decode(_ data: Data) throws -> SettlementDetail { try APIService.decoder().decode(SettlementDetail.self, from: data) }
    static func user(_ roles: [String], client: String? = nil) -> AuthenticatedUser {
        AuthenticatedUser(id: "test", username: "test", roles: roles, clientId: client, partyId: party)
    }
    static var item: SettlementListItem {
        SettlementListItem(id: id, postedAtUtc: Date(), currency: .usd, gross: nil, clientId: nil, tradeId: nil, allocations: [])
    }
}
