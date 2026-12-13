import Foundation
import Observation

@MainActor @Observable final class ReportExportViewModel {
    var form = ReportExportForm() { didSet { metadata = nil; artifact = nil; error = nil } }
    private(set) var metadata: FinancialReportExport?
    private(set) var artifact: CSVArtifact?
    private(set) var isBusy = false
    private(set) var error: String?
    let user: AuthenticatedUser
    let allowedKinds: [FinancialExportKind]
    @ObservationIgnored private let repository: any ReportExportRepositoryProviding
    init(user: AuthenticatedUser, repository: any ReportExportRepositoryProviding) {
        self.user = user; allowedKinds = FinancialExportKind.allowed(for: user); self.repository = repository
    }
    func export() async {
        guard !isBusy, !allowedKinds.isEmpty else { return }
        isBusy = true; error = nil
        defer { isBusy = false }
        do {
            let filter = try form.filter(user: user)
            if metadata == nil { metadata = try await repository.create(kind: form.kind, filter: filter, userID: user.id) }
            guard let metadata else { throw APIError.invalidResponse }
            artifact = try await repository.download(metadata)
        } catch { self.error = clearingErrorMessage(error) }
    }
    func beginNew() {
        guard !isBusy, metadata != nil else { return }
        do {
            try repository.beginNew(kind: form.kind, filter: form.filter(user: user), userID: user.id)
            metadata = nil; artifact = nil; error = nil
        } catch { self.error = clearingErrorMessage(error) }
    }
}
