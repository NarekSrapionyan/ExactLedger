import Foundation

nonisolated enum L10n {
    private static func text(_ key: String) -> String {
        #if SWIFT_PACKAGE
        return englishCatalog[key] ?? key
        #else
        return Bundle.main.localizedString(forKey: key, value: nil, table: "Localizable")
        #endif
    }

    #if SWIFT_PACKAGE
    private static let englishCatalog: [String: String] = {
        guard let url = Bundle.module.url(forResource: "Localizable", withExtension: "xcstrings"),
              let data = try? Data(contentsOf: url),
              let catalog = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let strings = catalog["strings"] as? [String: [String: Any]] else { return [:] }
        return strings.compactMapValues { entry in
            let localizations = entry["localizations"] as? [String: [String: Any]]
            let unit = localizations?["en"]?["stringUnit"] as? [String: String]
            return unit?["value"]
        }
    }()
    #endif

    static var aLittleSeasonalWarmthForYourLedger: String { text("ui.aLittleSeasonalWarmthForYourLedger") }
    static var accessAndPermissionsAreManagedByYourOrganizationAdministrator: String { text("ui.accessAndPermissionsAreManagedByYourOrganizationAdministrator") }
    static var account: String { text("ui.account") }
    static var accountBalances: String { text("ui.accountBalances") }
    static var accountID: String { text("ui.accountID") }
    static var accountType: String { text("ui.accountType") }
    static func accountTypeValue(_ value1: String) -> String {
        String(format: text("ui.accountTypeValue"), locale: Locale.current, value1)
    }
    static func accountValue(_ value1: String) -> String {
        String(format: text("ui.accountValue"), locale: Locale.current, value1)
    }
    static var activity: String { text("ui.activity") }
    static var administrator: String { text("ui.administrator") }
    static var all: String { text("ui.all") }
    static var allStatuses: String { text("ui.allStatuses") }
    static var allTimeAllPayoutBatches: String { text("ui.allTimeAllPayoutBatches") }
    static var allTimeYourBeneficiaryAccount: String { text("ui.allTimeYourBeneficiaryAccount") }
    static var amount: String { text("ui.amount") }
    static var appearance: String { text("ui.appearance") }
    static var auditor: String { text("ui.auditor") }
    static var available: String { text("ui.available") }
    static var availableForPayout: String { text("ui.availableForPayout") }
    static var availableForPayoutIsThePayableLedgerBalanceAfterReservedFundsEscrowIsHeldSeparately: String { text("ui.availableForPayoutIsThePayableLedgerBalanceAfterReservedFundsEscrowIsHeldSeparately") }
    static var backToSignIn: String { text("ui.backToSignIn") }
    static var balance: String { text("ui.balance") }
    static var balanceSummariesAreNotIncludedInYourAccountSPermissions: String { text("ui.balanceSummariesAreNotIncludedInYourAccountSPermissions") }
    static var batchID: String { text("ui.batchID") }
    static var beneficiaryID: String { text("ui.beneficiaryID") }
    static func beneficiaryValue(_ value1: String) -> String {
        String(format: text("ui.beneficiaryValue"), locale: Locale.current, value1)
    }
    static var businessDate: String { text("ui.businessDate") }
    static func businessDateValue(_ value1: String) -> String {
        String(format: text("ui.businessDateValue"), locale: Locale.current, value1)
    }
    static var cancel: String { text("ui.cancel") }
    static var checkYourUsernameAndPasswordAndTryAgain: String { text("ui.checkYourUsernameAndPasswordAndTryAgain") }
    static var clearing: String { text("ui.clearing") }
    static var clearingUsesSimulatedBankConfirmationExportingACSVDoesNotExecuteABankTransfer: String { text("ui.clearingUsesSimulatedBankConfirmationExportingACSVDoesNotExecuteABankTransfer") }
    static var client: String { text("ui.client") }
    static func clientValue(_ value1: String) -> String {
        String(format: text("ui.clientValue"), locale: Locale.current, value1)
    }
    static var close: String { text("ui.close") }
    static var confirmRelease: String { text("ui.confirmRelease") }
    static var confirmedPayouts: String { text("ui.confirmedPayouts") }
    static var confirmedPayoutsAllTime: String { text("ui.confirmedPayoutsAllTime") }
    static var confirmedPayoutsIsAnAllTimeTotalForTheSelectedCurrency: String { text("ui.confirmedPayoutsIsAnAllTimeTotalForTheSelectedCurrency") }
    static var credit: String { text("ui.credit") }
    static var currenciesAreTrackedSeparatelyAndNeverCombined: String { text("ui.currenciesAreTrackedSeparatelyAndNeverCombined") }
    static var currency: String { text("ui.currency") }
    static var currentBalancesAllAccounts: String { text("ui.currentBalancesAllAccounts") }
    static var datesShownInLocalTimeEntriesFollowStatementOrder: String { text("ui.datesShownInLocalTimeEntriesFollowStatementOrder") }
    static var debit: String { text("ui.debit") }
    static var deductions: String { text("ui.deductions") }
    static var done: String { text("ui.done") }
    static var doubleTapToSwitchAppearance: String { text("ui.doubleTapToSwitchAppearance") }
    static var due: String { text("ui.due") }
    static func dueValueLocalTime(_ value1: String) -> String {
        String(format: text("ui.dueValueLocalTime"), locale: Locale.current, value1)
    }
    static var enterYourExternallyProvisionedCredentialsToContinue: String { text("ui.enterYourExternallyProvisionedCredentialsToContinue") }
    static var enterYourPassword: String { text("ui.enterYourPassword") }
    static var enterYourUsername: String { text("ui.enterYourUsername") }
    static var entryDetails: String { text("ui.entryDetails") }
    static func entryValue(_ value1: String) -> String {
        String(format: text("ui.entryValue"), locale: Locale.current, value1)
    }
    static var escrow: String { text("ui.escrow") }
    static var escrowHolds: String { text("ui.escrowHolds") }
    static var escrowRelease: String { text("ui.escrowRelease") }
    static var escrowReleased: String { text("ui.escrowReleased") }
    static var exactledger: String { text("ui.exactledger") }
    static var exploreBalancesAndPayoutActivity: String { text("ui.exploreBalancesAndPayoutActivity") }
    static var filterByCurrency: String { text("ui.filterByCurrency") }
    static var financeOperator: String { text("ui.financeOperator") }
    static var fullReportTotals: String { text("ui.fullReportTotals") }
    static var fundsReleased: String { text("ui.fundsReleased") }
    static var grossAllocations: String { text("ui.grossAllocations") }
    static var grossSettlement: String { text("ui.grossSettlement") }
    static var held: String { text("ui.held") }
    static var heldInEscrow: String { text("ui.heldInEscrow") }
    static var hidePassword: String { text("ui.hidePassword") }
    static var holdDetails: String { text("ui.holdDetails") }
    static func holdValue(_ value1: String) -> String {
        String(format: text("ui.holdValue"), locale: Locale.current, value1)
    }
    static var holidayEdition: String { text("ui.holidayEdition") }
    static var holidayOn: String { text("ui.holidayOn") }
    static func idValue(_ value1: String) -> String {
        String(format: text("ui.idValue"), locale: Locale.current, value1)
    }
    static var instructionID: String { text("ui.instructionID") }
    static var integrator: String { text("ui.integrator") }
    static func journalEntryValue(_ value1: String) -> String {
        String(format: text("ui.journalEntryValue"), locale: Locale.current, value1)
    }
    static func journalValue(_ value1: String) -> String {
        String(format: text("ui.journalValue"), locale: Locale.current, value1)
    }
    static var loadMoreActivity: String { text("ui.loadMoreActivity") }
    static var loadMoreHolds: String { text("ui.loadMoreHolds") }
    static var loadMoreHoldsOrChooseAnotherStatus: String { text("ui.loadMoreHoldsOrChooseAnotherStatus") }
    static var loadMoreRecords: String { text("ui.loadMoreRecords") }
    static var loadMoreSettlements: String { text("ui.loadMoreSettlements") }
    static var loadingHolds: String { text("ui.loadingHolds") }
    static var loadingMore: String { text("ui.loadingMore") }
    static var loadingReport: String { text("ui.loadingReport") }
    static var loadingSettlements: String { text("ui.loadingSettlements") }
    static var loadingStatement: String { text("ui.loadingStatement") }
    static func loadingValueOverview(_ value1: String) -> String {
        String(format: text("ui.loadingValueOverview"), locale: Locale.current, value1)
    }
    static var mockDataDemoPasswordDemo: String { text("ui.mockDataDemoPasswordDemo") }
    static var more: String { text("ui.more") }
    static var netEscrowMovement: String { text("ui.netEscrowMovement") }
    static var noActivity: String { text("ui.noActivity") }
    static var noMatchingHolds: String { text("ui.noMatchingHolds") }
    static var noMatchingSettlements: String { text("ui.noMatchingSettlements") }
    static var noRecords: String { text("ui.noRecords") }
    static var noSettlementsInThisCurrencyAreAvailableToYourAccount: String { text("ui.noSettlementsInThisCurrencyAreAvailableToYourAccount") }
    static var noSettlementsYet: String { text("ui.noSettlementsYet") }
    static var noStatementEntriesInThisCurrencyYet: String { text("ui.noStatementEntriesInThisCurrencyYet") }
    static func noValueSettlementsAreAvailableToYourAccount(_ value1: String) -> String {
        String(format: text("ui.noValueSettlementsAreAvailableToYourAccount"), locale: Locale.current, value1)
    }
    static var notAvailable: String { text("ui.notAvailable") }
    static var off: String { text("ui.off") }
    static var on: String { text("ui.on") }
    static var onlyTheAllocationsReturnedForYourAccountAreShown: String { text("ui.onlyTheAllocationsReturnedForYourAccountAreShown") }
    static var overview: String { text("ui.overview") }
    static var password: String { text("ui.password") }
    static var payable: String { text("ui.payable") }
    static var payableLedgerBalance: String { text("ui.payableLedgerBalance") }
    static var payee: String { text("ui.payee") }
    static var payout: String { text("ui.payout") }
    static var payoutInstructions: String { text("ui.payoutInstructions") }
    static var platformCommission: String { text("ui.platformCommission") }
    static var pleaseTryAgain: String { text("ui.pleaseTryAgain") }
    static func postedValue(_ value1: String) -> String {
        String(format: text("ui.postedValue"), locale: Locale.current, value1)
    }
    static var preferences: String { text("ui.preferences") }
    static var processingFee: String { text("ui.processingFee") }
    static var recentSettlements: String { text("ui.recentSettlements") }
    static var recordDetails: String { text("ui.recordDetails") }
    static var records: String { text("ui.records") }
    static var reference: String { text("ui.reference") }
    static var refreshReport: String { text("ui.refreshReport") }
    static var refreshStatement: String { text("ui.refreshStatement") }
    static var refund: String { text("ui.refund") }
    static var refunded: String { text("ui.refunded") }
    static func releaseConfirmationFailure(_ value1: String) -> String {
        String(format: text("ui.releaseConfirmationFailure"), locale: Locale.current, value1)
    }
    static var releaseDate: String { text("ui.releaseDate") }
    static var releaseFunds: String { text("ui.releaseFunds") }
    static var releaseToPayable: String { text("ui.releaseToPayable") }
    static var released: String { text("ui.released") }
    static func releasedAmount(_ value1: String) -> String {
        String(format: text("ui.releasedAmount"), locale: Locale.current, value1)
    }
    static func releasedAt(_ value1: String) -> String {
        String(format: text("ui.releasedAt"), locale: Locale.current, value1)
    }
    static var report: String { text("ui.report") }
    static var reports: String { text("ui.reports") }
    static var reservation: String { text("ui.reservation") }
    static var reserved: String { text("ui.reserved") }
    static var reservedForPayout: String { text("ui.reservedForPayout") }
    static var restoringYourSession: String { text("ui.restoringYourSession") }
    static var revenue: String { text("ui.revenue") }
    static var scheduler: String { text("ui.scheduler") }
    static var searchAppliesToLoadedRecordsTryAnotherReferenceOrLoadMoreRecordsBelow: String { text("ui.searchAppliesToLoadedRecordsTryAnotherReferenceOrLoadMoreRecordsBelow") }
    static var searchLoadedSettlements: String { text("ui.searchLoadedSettlements") }
    static var settings: String { text("ui.settings") }
    static var settlement: String { text("ui.settlement") }
    static var settlementID: String { text("ui.settlementID") }
    static var settlementSummary: String { text("ui.settlementSummary") }
    static func settlementReference(_ value1: String) -> String {
        String(format: text("ui.settlementReference"), locale: Locale.current, value1)
    }
    static func shortSettlementReference(_ value1: String) -> String {
        String(format: text("ui.shortSettlementReference"), locale: Locale.current, value1)
    }
    static func settlementIdentifier(_ value1: String) -> String {
        String(format: text("ui.settlementIdentifier"), locale: Locale.current, value1)
    }
    static var settlements: String { text("ui.settlements") }
    static var showPassword: String { text("ui.showPassword") }
    static var showingThe5MostRecentSettlementsInThisCurrency: String { text("ui.showingThe5MostRecentSettlementsInThisCurrency") }
    static var signIn: String { text("ui.signIn") }
    static var signInToYourLedger: String { text("ui.signInToYourLedger") }
    static var signOut: String { text("ui.signOut") }
    static var signedIn: String { text("ui.signedIn") }
    static var signingIn: String { text("ui.signingIn") }
    static var snowfall: String { text("ui.snowfall") }
    static var snowfallAnimationIsPausedWhileReduceMotionIsEnabled: String { text("ui.snowfallAnimationIsPausedWhileReduceMotionIsEnabled") }
    static var statementTotals: String { text("ui.statementTotals") }
    static var statementUnavailable: String { text("ui.statementUnavailable") }
    static var statements: String { text("ui.statements") }
    static var status: String { text("ui.status") }
    static var statusFiltersApplyToLoadedHolds: String { text("ui.statusFiltersApplyToLoadedHolds") }
    static var theAPIAddressIsNotConfiguredContactYourAdministrator: String { text("ui.theAPIAddressIsNotConfiguredContactYourAdministrator") }
    static var theBeneficiaryOrAccountIsInactiveThisHoldCannotBeReleasedYet: String { text("ui.theBeneficiaryOrAccountIsInactiveThisHoldCannotBeReleasedYet") }
    static var theReportChangedWhileLoadingRefreshToLoadTheLatestRecordsAndTotals: String { text("ui.theReportChangedWhileLoadingRefreshToLoadTheLatestRecordsAndTotals") }
    static var theRequestCouldNotBeProcessedPleaseTryAgainOrContactYourAdministrator: String { text("ui.theRequestCouldNotBeProcessedPleaseTryAgainOrContactYourAdministrator") }
    static var theServerChecksTheReleaseDateAndAccountEligibilityWhenYouConfirm: String { text("ui.theServerChecksTheReleaseDateAndAccountEligibilityWhenYouConfirm") }
    static var theServerReturnedAnUnexpectedResponsePleaseTryAgain: String { text("ui.theServerReturnedAnUnexpectedResponsePleaseTryAgain") }
    static var theServiceIsTemporarilyUnavailablePleaseTryAgain: String { text("ui.theServiceIsTemporarilyUnavailablePleaseTryAgain") }
    static var theStatementChangedWhileLoadingRefreshToLoadTheLatestRecordsAndTotals: String { text("ui.theStatementChangedWhileLoadingRefreshToLoadTheLatestRecordsAndTotals") }
    static var theUsernameOrPasswordIsIncorrectPleaseTryAgain: String { text("ui.theUsernameOrPasswordIsIncorrectPleaseTryAgain") }
    static var thereAreNoRecordsForThisReportAndCurrency: String { text("ui.thereAreNoRecordsForThisReportAndCurrency") }
    static var thisHoldCanNoLongerBeReleasedCloseThisSheetAndRefreshTheList: String { text("ui.thisHoldCanNoLongerBeReleasedCloseThisSheetAndRefreshTheList") }
    static var thisHoldIsNotDueAccordingToTheServerRefreshTheListBeforeTryingAgain: String { text("ui.thisHoldIsNotDueAccordingToTheServerRefreshTheListBeforeTryingAgain") }
    static var thisMovesTheFullHeldAmountToTheBeneficiarySPayableBalanceItDoesNotSendAPayout: String { text("ui.thisMovesTheFullHeldAmountToTheBeneficiarySPayableBalanceItDoesNotSendAPayout") }
    static var tooManySignInAttemptsPleaseWaitAMinuteBeforeTryingAgain: String { text("ui.tooManySignInAttemptsPleaseWaitAMinuteBeforeTryingAgain") }
    static func fullReportRecordCount(_ value1: Int) -> String {
        String(format: text("ui.fullReportRecordCount"), locale: Locale.current, value1)
    }
    static var totalsCoverTheFullStatementNetEscrowMovementIncludesHoldsAndReleasesTheseAreActivityTotals: String { text("ui.totalsCoverTheFullStatementNetEscrowMovementIncludesHoldsAndReleasesTheseAreActivityTotals") }
    static var trackFundsHeldUntilTheirReleaseDate: String { text("ui.trackFundsHeldUntilTheirReleaseDate") }
    static var tradeReference: String { text("ui.tradeReference") }
    static var tryADifferentCurrencyOrStatus: String { text("ui.tryADifferentCurrencyOrStatus") }
    static var tryAgain: String { text("ui.tryAgain") }
    static var unableToConnectCheckYourConnectionAndTryAgain: String { text("ui.unableToConnectCheckYourConnectionAndTryAgain") }
    static var unableToLoadEscrow: String { text("ui.unableToLoadEscrow") }
    static var unableToLoadOverview: String { text("ui.unableToLoadOverview") }
    static var unableToLoadReport: String { text("ui.unableToLoadReport") }
    static var unableToLoadSettlements: String { text("ui.unableToLoadSettlements") }
    static var unableToRestoreSession: String { text("ui.unableToRestoreSession") }
    static var unableToStart: String { text("ui.unableToStart") }
    static var understandingYourBalances: String { text("ui.understandingYourBalances") }
    static func updatedValue(_ value1: String) -> String {
        String(format: text("ui.updatedValue"), locale: Locale.current, value1)
    }
    static func updatedValuePullToRefresh(_ value1: String) -> String {
        String(format: text("ui.updatedValuePullToRefresh"), locale: Locale.current, value1)
    }
    static var useTheHolidayPaletteAndSeasonalIllustrationsThroughoutExactLedgerYourSelectionIsSavedOnThi: String { text("ui.useTheHolidayPaletteAndSeasonalIllustrationsThroughoutExactLedgerYourSelectionIsSavedOnThi") }
    static var username: String { text("ui.username") }
    static func loadedSettlementCount(_ value1: Int) -> String {
        String(format: text("ui.loadedSettlementCount"), locale: Locale.current, value1)
    }
    static func loadedRecordCount(_ value1: Int, _ value2: Int) -> String {
        String(format: text("ui.loadedRecordCount"), locale: Locale.current, value1, value2)
    }
    static func allocationAmount(_ value1: String, _ value2: String) -> String {
        String(format: text("ui.allocationAmount"), locale: Locale.current, value1, value2)
    }
    static var viewAllSettlements: String { text("ui.viewAllSettlements") }
    static var youDoNotHavePermissionToPerformThisAction: String { text("ui.youDoNotHavePermissionToPerformThisAction") }
    static var yourAccess: String { text("ui.yourAccess") }
    static var yourAccount: String { text("ui.yourAccount") }
    static var yourAccountHasNoBeneficiaryAssignedContactYourAdministratorToAccessStatements: String { text("ui.yourAccountHasNoBeneficiaryAssignedContactYourAdministratorToAccessStatements") }
    static var yourAllocationsEscrowActivityAndPayouts: String { text("ui.yourAllocationsEscrowActivityAndPayouts") }
    static func yourAllocationsValue(_ value1: String) -> String {
        String(format: text("ui.yourAllocationsValue"), locale: Locale.current, value1)
    }
    static var yourAvailableForPayout: String { text("ui.yourAvailableForPayout") }
    static var yourPermittedAllocations: String { text("ui.yourPermittedAllocations") }
    static var yourRecentSettlements: String { text("ui.yourRecentSettlements") }
    static var yourRoleHasReadOnlyAccessToEscrow: String { text("ui.yourRoleHasReadOnlyAccessToEscrow") }
    static var yourSessionHasExpiredSignInAgainToContinue: String { text("ui.yourSessionHasExpiredSignInAgainToContinue") }
    static var yourSettlement: String { text("ui.yourSettlement") }

    static var unableToAccessSecureSessionStorage: String { text("ui.unableToAccessSecureSessionStorage") }

    static func displayValue(_ value: String) -> String {
        switch value {
        case "FinanceOperator": L10n.financeOperator
        case "ConfigurationAdministrator": L10n.administrator
        case "Auditor": L10n.auditor
        case "Integrator": L10n.integrator
        case "Payee": L10n.payee
        case "Scheduler": L10n.scheduler
        case "Settlement": L10n.settlement
        case "Reservation": L10n.reservation
        case "Refund": L10n.refund
        case "Payout": L10n.payout
        case "EscrowRelease": L10n.escrowRelease
        case "Payable": L10n.payable
        case "Escrow": L10n.escrow
        case "Revenue": L10n.revenue
        case "Clearing": L10n.clearing
        default: value
        }
    }
}
