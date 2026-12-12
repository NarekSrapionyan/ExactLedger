import Foundation

enum APIError: Error, LocalizedError {
    case configuration
    case transport
    case invalidResponse
    case sessionExpired
    case rejected(status: Int, problem: APIProblem?, retryAfter: String?)

    var errorDescription: String? {
        switch self {
        case .configuration:
            return L10n.theAPIAddressIsNotConfiguredContactYourAdministrator
        case .transport:
            return L10n.unableToConnectCheckYourConnectionAndTryAgain
        case .invalidResponse:
            return L10n.theServerReturnedAnUnexpectedResponsePleaseTryAgain
        case .sessionExpired:
            return L10n.yourSessionHasExpiredSignInAgainToContinue
        case let .rejected(status, problem, _):
            if problem?.code == "INVALID_CREDENTIALS" {
                return L10n.theUsernameOrPasswordIsIncorrectPleaseTryAgain
            }
            switch status {
            case 400:
                if problem?.errors?["username"] != nil || problem?.errors?["password"] != nil {
                    return L10n.checkYourUsernameAndPasswordAndTryAgain
                }
                return L10n.theRequestCouldNotBeProcessedPleaseTryAgainOrContactYourAdministrator
            case 401: return L10n.yourSessionHasExpiredSignInAgainToContinue
            case 403: return L10n.youDoNotHavePermissionToPerformThisAction
            case 429: return L10n.tooManySignInAttemptsPleaseWaitAMinuteBeforeTryingAgain
            default: return L10n.theServiceIsTemporarilyUnavailablePleaseTryAgain
            }
        }
    }
}
