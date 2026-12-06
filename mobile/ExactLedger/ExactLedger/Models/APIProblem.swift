import Foundation

struct APIProblem: Decodable, Sendable {
    let code: String?
    let message: String?
    let title: String?
    let correlationId: String?
    let errors: [String: [String]]?
}
