import Foundation

struct APIProblem: Decodable, Sendable {
    let code: String?
    let message: String?
    let title: String?
    let correlationId: String?
    var details: [APIProblemDetail]? = nil
    let errors: [String: [String]]?
}

struct APIProblemDetail: Decodable, Sendable { let code: String; let subject: String?; let line: Int }
