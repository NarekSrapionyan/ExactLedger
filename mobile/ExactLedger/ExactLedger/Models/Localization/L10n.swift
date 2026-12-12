import Foundation

nonisolated enum L10n {
    static var adminFieldRegionCode: String { text("configuration.adminFieldRegionCode") }
    static var adminFieldDeductionTypeCode: String { text("configuration.adminFieldDeductionTypeCode") }
    static var adminFieldRateUnits: String { text("configuration.adminFieldRateUnits") }
    static var adminFieldSequence: String { text("configuration.adminFieldSequence") }
    static var adminFieldBeneficiaryAccountId: String { text("configuration.adminFieldBeneficiaryAccountId") }
    static var adminFieldClientId: String { text("configuration.adminFieldClientId") }
    static var adminFieldCorporateCode: String { text("configuration.adminFieldCorporateCode") }
    static var adminFieldCommissionRateUnits: String { text("configuration.adminFieldCommissionRateUnits") }
    static var adminFieldProcessorRateUnits: String { text("configuration.adminFieldProcessorRateUnits") }
    static var adminFieldProcessorFixed: String { text("configuration.adminFieldProcessorFixed") }
    static var adminFieldProcessorFloor: String { text("configuration.adminFieldProcessorFloor") }
    static var adminFieldProcessorCap: String { text("configuration.adminFieldProcessorCap") }
    static var adminFieldEscrowRateUnits: String { text("configuration.adminFieldEscrowRateUnits") }
    static var adminFieldHoldDays: String { text("configuration.adminFieldHoldDays") }
    static var adminFieldCommissionAccountId: String { text("configuration.adminFieldCommissionAccountId") }
    static var adminFieldProcessorAccountId: String { text("configuration.adminFieldProcessorAccountId") }
    static var adminFieldSourceNote: String { text("configuration.adminFieldSourceNote") }
    static var adminFieldNote: String { text("configuration.adminFieldNote") }
    static var adminFieldGross: String { text("configuration.adminFieldGross") }
    static var adminFieldShare: String { text("configuration.adminFieldShare") }
    static var adminFieldExpectedDeduction: String { text("configuration.adminFieldExpectedDeduction") }
    static var adminFieldExpectedCommission: String { text("configuration.adminFieldExpectedCommission") }
    static var adminFieldExpectedProcessor: String { text("configuration.adminFieldExpectedProcessor") }
    static var adminFieldExpectedEscrow: String { text("configuration.adminFieldExpectedEscrow") }
    static var adminFieldExpectedPayable: String { text("configuration.adminFieldExpectedPayable") }
    static var adminTitle: String { text("configuration.adminTitle") }
    static var adminRules: String { text("configuration.adminRules") }
    static var adminProfiles: String { text("configuration.adminProfiles") }
    static var adminParticipants: String { text("configuration.adminParticipants") }
    static var adminCreateParticipant: String { text("configuration.adminCreateParticipant") }
    static var adminName: String { text("configuration.adminName") }
    static var adminPayoutEligible: String { text("configuration.adminPayoutEligible") }
    static var adminCreate: String { text("configuration.adminCreate") }
    static var adminNewRule: String { text("configuration.adminNewRule") }
    static var adminNewProfile: String { text("configuration.adminNewProfile") }
    static var adminSave: String { text("configuration.adminSave") }
    static var adminValidate: String { text("configuration.adminValidate") }
    static var adminPublish: String { text("configuration.adminPublish") }
    static var adminReplace: String { text("configuration.adminReplace") }
    static var adminFixtures: String { text("configuration.adminFixtures") }
    static var adminAddFixture: String { text("configuration.adminAddFixture") }
    static var adminRemoveFixture: String { text("configuration.adminRemoveFixture") }
    static var adminValidated: String { text("configuration.adminValidated") }
    static var adminDraft: String { text("configuration.adminDraft") }
    static var adminPublished: String { text("configuration.adminPublished") }
    static var adminReadOnly: String { text("configuration.adminReadOnly") }
    static var adminIntervalError: String { text("configuration.adminIntervalError") }
    static var adminCheckField: String { text("configuration.adminCheckField") }
    static var adminConflict: String { text("configuration.adminConflict") }
    static var adminMissing: String { text("configuration.adminMissing") }
    static var adminSelect: String { text("configuration.adminSelect") }
    static var adminRateHelp: String { text("configuration.adminRateHelp") }
    static var adminPeriodHelp: String { text("configuration.adminPeriodHelp") }
    static var adminFixtureHelp: String { text("configuration.adminFixtureHelp") }
    static var adminEmpty: String { text("configuration.adminEmpty") }
    static var adminParticipantCreated: String { text("configuration.adminParticipantCreated") }
    static var adminSaved: String { text("configuration.adminSaved") }
    static var adminPublishedSuccess: String { text("configuration.adminPublishedSuccess") }
    static var adminReload: String { text("configuration.adminReload") }
    static var adminParticipantHelp: String { text("configuration.adminParticipantHelp") }
    static var adminVersion: String { text("configuration.adminVersion") }
    static var adminStableID: String { text("configuration.adminStableID") }
    static var adminStart: String { text("configuration.adminStart") }
    static var adminEnd: String { text("configuration.adminEnd") }
    static var adminSynthetic: String { text("configuration.adminSynthetic") }
    static var adminRounding: String { text("configuration.adminRounding") }
    static var adminCurrency: String { text("configuration.adminCurrency") }
    static var adminCancel: String { text("configuration.adminCancel") }
    static var adminBusy: String { text("configuration.adminBusy") }
    static var adminNoPermission: String { text("configuration.adminNoPermission") }
    static var adminLoadError: String { text("configuration.adminLoadError") }
    static var adminReplacementHelp: String { text("configuration.adminReplacementHelp") }
    static var adminNoAccounts: String { text("configuration.adminNoAccounts") }
    static var adminView: String { text("configuration.adminView") }
    static var adminCreateFailed: String { text("configuration.adminCreateFailed") }
    static var adminDraftExists: String { text("configuration.adminDraftExists") }

    static var adminFixtureFailed: String { text("configuration.adminFixtureFailed") }
    static var adminInvalidAccount: String { text("configuration.adminInvalidAccount") }
    static var clearingTitle: String { text("clearing.clearingTitle") }
    static var clearingPrepared: String { text("clearing.clearingPrepared") }
    static var clearingExported: String { text("clearing.clearingExported") }
    static var clearingConfirmed: String { text("clearing.clearingConfirmed") }
    static var clearingPrepare: String { text("clearing.clearingPrepare") }
    static var clearingFrozenTotal: String { text("clearing.clearingFrozenTotal") }
    static var clearingReservations: String { text("clearing.clearingReservations") }
    static var clearingPayments: String { text("clearing.clearingPayments") }
    static var clearingExportPayout: String { text("clearing.clearingExportPayout") }
    static var clearingExportOnly: String { text("clearing.clearingExportOnly") }
    static var clearingSynthetic: String { text("clearing.clearingSynthetic") }
    static var clearingGenerate: String { text("clearing.clearingGenerate") }
    static var clearingConfirm: String { text("clearing.clearingConfirm") }
    static var clearingConfirmQuestion: String { text("clearing.clearingConfirmQuestion") }
    static var clearingConfirmExplanation: String { text("clearing.clearingConfirmExplanation") }
    static var clearingConfirmRetry: String { text("clearing.clearingConfirmRetry") }
    static var clearingPending: String { text("clearing.clearingPending") }
    static var clearingMismatch: String { text("clearing.clearingMismatch") }
    static var clearingLedgerBusy: String { text("clearing.clearingLedgerBusy") }
    static var clearingMismatchDemo: String { text("clearing.clearingMismatchDemo") }
    static var clearingMismatchDemoAccepted: String { text("clearing.clearingMismatchDemoAccepted") }
    static var clearingMismatchDemoHelp: String { text("clearing.clearingMismatchDemoHelp") }
    static var clearingMismatchDemoQuestion: String { text("clearing.clearingMismatchDemoQuestion") }
    static var clearingMismatchDemoRejected: String { text("clearing.clearingMismatchDemoRejected") }
    static var clearingMismatchDemoSubmit: String { text("clearing.clearingMismatchDemoSubmit") }
    static var clearingMismatchDemoUnavailable: String { text("clearing.clearingMismatchDemoUnavailable") }
    static var clearingPreparedExisting: String { text("clearing.clearingPreparedExisting") }
    static var clearingStatementConflict: String { text("clearing.clearingStatementConflict") }
    static var clearingInvalidStatement: String { text("clearing.clearingInvalidStatement") }
    static var clearingNotExported: String { text("clearing.clearingNotExported") }
    static var clearingUnconfirmedExists: String { text("clearing.clearingUnconfirmedExists") }
    static var clearingInvalidDate: String { text("clearing.clearingInvalidDate") }
    static var clearingExportConflict: String { text("clearing.clearingExportConflict") }
    static var clearingLine: String { text("clearing.clearingLine") }
    static var clearingTrialBalance: String { text("clearing.clearingTrialBalance") }
    static var clearingJournalRegister: String { text("clearing.clearingJournalRegister") }
    static var clearingPayeeStatement: String { text("clearing.clearingPayeeStatement") }
    static var clearingBatchSummary: String { text("clearing.clearingBatchSummary") }
    static var clearingReportExports: String { text("clearing.clearingReportExports") }
    static var clearingFilters: String { text("clearing.clearingFilters") }
    static var clearingDateFormat: String { text("clearing.clearingDateFormat") }
    static var clearingCutSequence: String { text("clearing.clearingCutSequence") }
    static var clearingPreparedMessage: String { text("clearing.clearingPreparedMessage") }
    static var clearingNothingToPrepare: String { text("clearing.clearingNothingToPrepare") }
    static var clearingConfirmedMessage: String { text("clearing.clearingConfirmedMessage") }
    static var clearingSaveFile: String { text("clearing.clearingSaveFile") }
    static var clearingShareFile: String { text("clearing.clearingShareFile") }
    static var clearingCSVPreview: String { text("clearing.clearingCSVPreview") }
    static var clearingHash: String { text("clearing.clearingHash") }
    static var clearingCut: String { text("clearing.clearingCut") }
    static var clearingEntries: String { text("clearing.clearingEntries") }
    static var clearingInstructionCount: String { text("clearing.clearingInstructionCount") }
    static var clearingInstructions: String { text("clearing.clearingInstructions") }
    static var clearingNoBatches: String { text("clearing.clearingNoBatches") }
    static var clearingUTCDate: String { text("clearing.clearingUTCDate") }
    static var clearingExportReport: String { text("clearing.clearingExportReport") }
    static var clearingNewReport: String { text("clearing.clearingNewReport") }
    static var clearingReportHelp: String { text("clearing.clearingReportHelp") }
    static var clearingFrom: String { text("clearing.clearingFrom") }
    static var clearingTo: String { text("clearing.clearingTo") }
    static var clearingParty: String { text("clearing.clearingParty") }
    static var clearingBatch: String { text("clearing.clearingBatch") }
    static var clearingSyntheticHelp: String { text("clearing.clearingSyntheticHelp") }
    static var clearingExportedAt: String { text("clearing.clearingExportedAt") }
    static var clearingConfirmedAt: String { text("clearing.clearingConfirmedAt") }
    static var clearingReload: String { text("clearing.clearingReload") }
    static var clearingRetryPrepare: String { text("clearing.clearingRetryPrepare") }
    static var clearingPreparePending: String { text("clearing.clearingPreparePending") }
    static var clearingSaveError: String { text("clearing.clearingSaveError") }
    static var clearingFrozenRows: String { text("clearing.clearingFrozenRows") }
    static var clearingStatus: String { text("clearing.clearingStatus") }
    static var clearingReportReady: String { text("clearing.clearingReportReady") }
    static var clearingReportTotals: String { text("clearing.clearingReportTotals") }
    static var clearingUnknown: String { text("clearing.clearingUnknown") }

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

    static var settlementNotAvailable: String { text("settlement.settlementNotAvailable") }
    static var loadingSettlementDetails: String { text("settlement.loadingSettlementDetails") }
    static var unableToLoadSettlement: String { text("settlement.unableToLoadSettlement") }
    static var calculationTrace: String { text("settlement.calculationTrace") }
    static var settlementDetails: String { text("settlement.settlementDetails") }
    static var postedAt: String { text("settlement.postedAt") }
    static var occurredAt: String { text("settlement.occurredAt") }
    static var region: String { text("settlement.region") }
    static var corporateCode: String { text("settlement.corporateCode") }
    static var allocations: String { text("settlement.allocations") }
    static var allocationBreakdownExplanation: String { text("settlement.allocationBreakdownExplanation") }
    static var lineID: String { text("settlement.lineID") }
    static var storedConfiguration: String { text("settlement.storedConfiguration") }
    static var storedBeneficiaryInputs: String { text("settlement.storedBeneficiaryInputs") }
    static var beneficiaryKind: String { text("settlement.beneficiaryKind") }
    static var weight: String { text("settlement.weight") }
    static var rateUnits: String { text("settlement.rateUnits") }
    static var rateUnitsExplanation: String { text("settlement.rateUnitsExplanation") }
    static var storedVerification: String { text("settlement.storedVerification") }
    static var journalEntryID: String { text("settlement.journalEntryID") }
    static var resultHash: String { text("settlement.resultHash") }
    static var storedHashExplanation: String { text("settlement.storedHashExplanation") }
    static var storedConfigurationExplanation: String { text("settlement.storedConfigurationExplanation") }
    static var regionalOutcome: String { text("settlement.regionalOutcome") }
    static var currencyReferenceVersion: String { text("settlement.currencyReferenceVersion") }
    static var currencyExponent: String { text("settlement.currencyExponent") }
    static var roundingPolicyVersion: String { text("settlement.roundingPolicyVersion") }
    static var calculationPolicyVersion: String { text("settlement.calculationPolicyVersion") }
    static var feeProfile: String { text("settlement.feeProfile") }
    static var regionalRules: String { text("settlement.regionalRules") }
    static var noStoredRegionalRules: String { text("settlement.noStoredRegionalRules") }
    static var accountMappings: String { text("settlement.accountMappings") }
    static var versionRecordID: String { text("settlement.versionRecordID") }
    static var profileID: String { text("settlement.profileID") }
    static var version: String { text("settlement.version") }
    static var commissionRateUnits: String { text("settlement.commissionRateUnits") }
    static var processorRateUnits: String { text("settlement.processorRateUnits") }
    static var processorFixed: String { text("settlement.processorFixed") }
    static var processorFloor: String { text("settlement.processorFloor") }
    static var processorCap: String { text("settlement.processorCap") }
    static var notSet: String { text("settlement.notSet") }
    static var escrowRateUnits: String { text("settlement.escrowRateUnits") }
    static var holdDays: String { text("settlement.holdDays") }
    static var roundingMode: String { text("settlement.roundingMode") }
    static var commissionAccountID: String { text("settlement.commissionAccountID") }
    static var processorAccountID: String { text("settlement.processorAccountID") }
    static var ruleID: String { text("settlement.ruleID") }
    static var sequence: String { text("settlement.sequence") }
    static var calculationBase: String { text("settlement.calculationBase") }
    static var beneficiaryAccountID: String { text("settlement.beneficiaryAccountID") }
    static var effectiveFrom: String { text("settlement.effectiveFrom") }
    static var effectiveUntilExclusive: String { text("settlement.effectiveUntilExclusive") }
    static var sourceNote: String { text("settlement.sourceNote") }
    static var syntheticConfiguration: String { text("settlement.syntheticConfiguration") }
    static var yes: String { text("settlement.yes") }
    static var no: String { text("settlement.no") }
    static var publishedBy: String { text("settlement.publishedBy") }
    static var publishedAt: String { text("settlement.publishedAt") }
    static var loadingTrace: String { text("settlement.loadingTrace") }
    static var unableToLoadTrace: String { text("settlement.unableToLoadTrace") }
    static var ownTraceExplanation: String { text("settlement.ownTraceExplanation") }
    static var noTraceSteps: String { text("settlement.noTraceSteps") }
    static var step: String { text("settlement.step") }
    static var result: String { text("settlement.result") }
    static var traceExplanation: String { text("settlement.traceExplanation") }
    static var numerator: String { text("settlement.numerator") }
    static var denominator: String { text("settlement.denominator") }
    static var quotient: String { text("settlement.quotient") }
    static var remainder: String { text("settlement.remainder") }
    static var tieBreakOrder: String { text("settlement.tieBreakOrder") }
    static var processorFee: String { text("settlement.processorFee") }
    static var commission: String { text("settlement.commission") }
    static var affiliate: String { text("settlement.affiliate") }
    static var regionalDeduction: String { text("settlement.regionalDeduction") }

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
        case "Processor": L10n.processorFee
        case "Commission": L10n.commission
        case "Affiliate": L10n.affiliate
        case "Regional": L10n.regionalDeduction
        case "Payable": L10n.payable
        case "Escrow": L10n.escrow
        case "Revenue": L10n.revenue
        case "Clearing": L10n.clearing
        default: value
        }
    }
}
