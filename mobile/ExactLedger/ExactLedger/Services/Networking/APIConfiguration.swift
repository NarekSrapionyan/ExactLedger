import Foundation

struct APIConfiguration {
    let baseURL: URL

    init(baseURL: URL) throws {
        guard baseURL.scheme == "https", baseURL.host != nil,
              baseURL.user == nil, baseURL.password == nil,
              baseURL.query == nil, baseURL.fragment == nil else {
            throw APIError.configuration
        }
        self.baseURL = baseURL
    }

    static func current(bundle: Bundle = .main) throws -> APIConfiguration {
        guard let value = bundle.object(forInfoDictionaryKey: "ExactLedgerAPIBaseURL") as? String,
              let url = URL(string: value) else { throw APIError.configuration }
        return try APIConfiguration(baseURL: url)
    }
}
