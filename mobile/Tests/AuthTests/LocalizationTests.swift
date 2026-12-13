import Foundation
import Testing
@testable import AuthTestSupport

@MainActor
struct LocalizationTests {
    @Test func formattedMessagesPreserveValuesAndDoNotExposeKeys() {
        #expect(L10n.loadedRecordCount(20, 42) == "20 of 42")
        #expect(L10n.allocationAmount("Payable", "KWD 1.025") == "Payable: KWD 1.025")
        #expect(L10n.clientValue("100% %@") == "Client: 100% %@")
        #expect(L10n.releaseConfirmationFailure("Offline").hasSuffix("Offline"))
    }
    @Test func labelsAreLocalizedWithoutChangingAPIValues() {
        #expect(EscrowState.held.rawValue == "Held")
        #expect(EscrowState.held.title == "Held")
        #expect(ReportKind.accountBalances.rawValue == "account-balances")
        #expect(ReportKind.accountBalances.title == "Account balances")
        #expect(SettlementFilter.all.title == "All")
        #expect(L10n.displayValue("FinanceOperator") == "Finance operator")
        #expect(L10n.displayValue("future-api-value") == "future-api-value")
    }
}
