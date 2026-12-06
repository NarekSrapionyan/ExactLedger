import Foundation

enum LedgerCurrency: String, Codable, CaseIterable, Identifiable, Sendable {
    case usd = "USD", jpy = "JPY", kwd = "KWD"
    var id: String { rawValue }
    var precision: Int {
        switch self { case .usd: 2; case .jpy: 0; case .kwd: 3 }
    }
}

/// Canonical API money. Aggregate values are not limited to Int64 or Decimal precision.
struct MoneyAmount: Decodable, Equatable, Sendable {
    let amount: String
    let currency: LedgerCurrency

    init(amount: String, currency: LedgerCurrency) throws {
        let pattern = currency.precision == 0 ? #"^-?(0|[1-9][0-9]*)$"# : "^-?(0|[1-9][0-9]*)\\.[0-9]{\(currency.precision)}$"
        guard amount.range(of: pattern, options: .regularExpression) == amount.startIndex..<amount.endIndex,
              !(amount.hasPrefix("-") && amount.allSatisfy { "-0.".contains($0) }) else { throw APIError.invalidResponse }
        self.amount = amount
        self.currency = currency
    }

    private enum CodingKeys: String, CodingKey { case amount, currency }
    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try self.init(amount: values.decode(String.self, forKey: .amount), currency: values.decode(LedgerCurrency.self, forKey: .currency))
    }

    static func zero(_ currency: LedgerCurrency) -> MoneyAmount {
        // Built from the supported currency's fixed precision, never from user input.
        try! MoneyAmount(amount: currency.precision == 0 ? "0" : "0." + String(repeating: "0", count: currency.precision), currency: currency)
    }

    var formatted: String {
        let parts = amount.replacingOccurrences(of: "-", with: "").split(separator: ".")
        let digits = Array(parts[0])
        let grouped = digits.enumerated().map { index, digit in
            (index > 0 && (digits.count - index) % 3 == 0 ? "," : "") + String(digit)
        }.joined()
        return currency.rawValue + " " + (amount.hasPrefix("-") ? "−" : "") + grouped + (parts.count == 2 ? "." + parts[1] : "")
    }

    /// Presentation aggregation of already-calculated server balances, without rounding or conversion.
    func adding(_ other: MoneyAmount) throws -> MoneyAmount {
        guard currency == other.currency else { throw APIError.invalidResponse }
        let left = minorDigits
        let right = other.minorDigits
        let leftNegative = amount.hasPrefix("-")
        let rightNegative = other.amount.hasPrefix("-")
        let digits: [Int]
        let negative: Bool
        if leftNegative == rightNegative {
            digits = Self.add(left, right)
            negative = leftNegative
        } else {
            let leftIsLarger = left.count != right.count ? left.count > right.count : !left.lexicographicallyPrecedes(right)
            digits = leftIsLarger ? Self.subtract(left, right) : Self.subtract(right, left)
            negative = leftIsLarger ? leftNegative : rightNegative
        }
        var text = digits.map(String.init).joined()
        let isZero = digits.allSatisfy { $0 == 0 }
        if text.count <= currency.precision { text = String(repeating: "0", count: currency.precision + 1 - text.count) + text }
        if currency.precision > 0 { text.insert(".", at: text.index(text.endIndex, offsetBy: -currency.precision)) }
        return try MoneyAmount(amount: (negative && !isZero ? "-" : "") + text, currency: currency)
    }

    private var minorDigits: [Int] {
        Self.normalized(amount.compactMap(\.wholeNumberValue))
    }
    private static func normalized(_ digits: [Int]) -> [Int] {
        let trimmed = Array(digits.drop(while: { $0 == 0 }))
        return trimmed.isEmpty ? [0] : trimmed
    }
    private static func add(_ left: [Int], _ right: [Int]) -> [Int] {
        let a = Array(left.reversed()), b = Array(right.reversed())
        var carry = 0, result: [Int] = []
        for index in 0..<max(a.count, b.count) {
            let sum = (index < a.count ? a[index] : 0) + (index < b.count ? b[index] : 0) + carry
            result.append(sum % 10)
            carry = sum / 10
        }
        if carry > 0 { result.append(carry) }
        return Array(result.reversed())
    }
    private static func subtract(_ larger: [Int], _ smaller: [Int]) -> [Int] {
        let a = Array(larger.reversed()), b = Array(smaller.reversed())
        var borrow = 0, result: [Int] = []
        for index in a.indices {
            var digit = a[index] - (index < b.count ? b[index] : 0) - borrow
            borrow = digit < 0 ? 1 : 0
            if digit < 0 { digit += 10 }
            result.append(digit)
        }
        return normalized(Array(result.reversed()))
    }
}
