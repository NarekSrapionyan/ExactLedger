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
            return "The API address is not configured. Contact your administrator."
        case .transport:
            return "Unable to connect. Check your connection and try again."
        case .invalidResponse:
            return "The server returned an unexpected response. Please try again."
        case .sessionExpired:
            return "Your session has expired. Sign in again to continue."
        case let .rejected(status, problem, _):
            if problem?.code == "INVALID_CREDENTIALS" {
                return "The username or password is incorrect. Please try again."
            }
            switch status {
            case 400:
                if problem?.errors?["username"] != nil || problem?.errors?["password"] != nil {
                    return "Check your username and password and try again."
                }
                return "The request could not be processed. Please try again or contact your administrator."
            case 401: return "Your session has expired. Sign in again to continue."
            case 403: return "You do not have permission to perform this action."
            case 429: return "Too many sign-in attempts. Please wait a minute before trying again."
            default: return "The service is temporarily unavailable. Please try again."
            }
        }
    }
}
