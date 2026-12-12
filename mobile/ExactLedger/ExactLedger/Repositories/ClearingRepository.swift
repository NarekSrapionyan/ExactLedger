import Foundation

@MainActor protocol ClearingRepositoryProviding {
    func list(offset: Int) async throws -> [ClearingBatch]
    func read(id: UUID) async throws -> ClearingBatch
    func prepare(_ request: PrepareClearingRequest) async throws -> PreparedClearing?
    func export(id: UUID) async throws -> ClearingBatch
    func payout(_ batch: ClearingBatch) async throws -> CSVArtifact
    func statement(id: UUID) async throws -> CSVArtifact
    func confirm(_ batch: ClearingBatch, statement: CSVArtifact) async throws -> ClearingBatch
}
@MainActor final class ClearingRepository: ClearingRepositoryProviding {
    private let apiService: any ClearingAPIProviding
    init(apiService: any ClearingAPIProviding) { self.apiService = apiService }
    func list(offset: Int) async throws -> [ClearingBatch] { try await apiService.clearingBatches(offset: offset).map { try validate($0) } }
    func read(id: UUID) async throws -> ClearingBatch { try validate(try await apiService.clearingBatch(id: id), id: id) }
    func prepare(_ request: PrepareClearingRequest) async throws -> PreparedClearing? {
        guard let prepared = try await apiService.prepareClearing(request) else { return nil }
        let batch = prepared.batch
        guard batch.businessDate == request.businessDate, batch.currency == request.currency else { throw APIError.invalidResponse }
        return PreparedClearing(batch: try validate(batch), created: prepared.created)
    }
    func export(id: UUID) async throws -> ClearingBatch {
        let batch = try validate(try await apiService.exportClearing(id: id), id: id)
        guard batch.export != nil else { throw APIError.invalidResponse }
        return batch
    }
    func payout(_ batch: ClearingBatch) async throws -> CSVArtifact {
        guard let metadata = batch.export else { throw APIError.invalidResponse }
        return try CSVArtifact(filename: "payouts-" + batch.id.uuidString + ".csv", response: await apiService.downloadPayout(id: batch.id), expectedHash: metadata.sha256)
    }
    func statement(id: UUID) async throws -> CSVArtifact {
        let artifact = try CSVArtifact(filename: "SYNTHETIC-statement-" + id.uuidString + ".csv", response: await apiService.simulateStatement(id: id))
        guard artifact.data.count <= 1_048_576 else { throw APIError.invalidResponse }
        return artifact
    }
    func confirm(_ batch: ClearingBatch, statement: CSVArtifact) async throws -> ClearingBatch {
        let result = try validate(try await apiService.confirmClearing(id: batch.id, statement: statement.data), id: batch.id)
        guard result.state == .confirmed, result.currency == batch.currency, result.total == batch.total,
              result.confirmation?.statementSha256 == statement.sha256 else { throw APIError.invalidResponse }
        return result
    }
    private func validate(_ batch: ClearingBatch, id: UUID? = nil) throws -> ClearingBatch {
        guard id == nil || batch.id == id, batch.total.currency == batch.currency,
              batch.entryCount >= 0, batch.cutSequence >= 0,
              Set(batch.instructions.map(\.id)).count == batch.instructions.count,
              Set(batch.instructions.map(\.reference)).count == batch.instructions.count else { throw APIError.invalidResponse }
        var total = MoneyAmount.zero(batch.currency)
        for instruction in batch.instructions {
            guard instruction.amount.currency == batch.currency, !instruction.amount.amount.hasPrefix("-") else { throw APIError.invalidResponse }
            total = try total.adding(instruction.amount)
        }
        guard total == batch.total else { throw APIError.invalidResponse }
        if let export = batch.export {
            guard export.total == total, export.recordCount == batch.instructions.count else { throw APIError.invalidResponse }
        }
        if let confirmation = batch.confirmation {
            guard confirmation.total == total, confirmation.instructionCount == batch.instructions.count else { throw APIError.invalidResponse }
        }
        switch batch.state {
        case .prepared: guard batch.export == nil && batch.confirmation == nil else { throw APIError.invalidResponse }
        case .exported: guard batch.export != nil && batch.confirmation == nil else { throw APIError.invalidResponse }
        case .confirmed: guard batch.export != nil && batch.confirmation != nil else { throw APIError.invalidResponse }
        }
        return batch
    }
}
