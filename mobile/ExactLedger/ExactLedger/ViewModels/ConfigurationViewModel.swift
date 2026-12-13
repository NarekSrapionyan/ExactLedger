import Foundation
import Observation

@MainActor @Observable final class ConfigurationViewModel {
    let access: ConfigurationAccess
    private(set) var catalog = ConfigurationCatalog()
    private(set) var isLoading = false
    private(set) var error: String?
    let repository: any ConfigurationRepositoryProviding
    init(user: AuthenticatedUser, repository: any ConfigurationRepositoryProviding) {
        access = ConfigurationAccess(user: user); self.repository = repository
    }
    func load() async {
        guard access.canRead, !isLoading else { return }
        isLoading = true; error = nil
        defer { isLoading = false }
        do { let result = try await repository.load(); try Task.checkCancellation(); catalog = result }
        catch is CancellationError { }
        catch { self.error = configurationErrorMessage(error) }
    }
}

@MainActor @Observable final class ConfigurationEditorViewModel {
    var draft: ConfigurationDraft { didSet { validated = false; saved = false; message = nil } }
    private(set) var record: ConfigurationVersion?
    private(set) var isBusy = false
    private(set) var validated = false
    private(set) var saved = false
    private(set) var error: String?
    private(set) var message: String?
    private(set) var completed = false
    let canManage: Bool
    let replacement: Bool
    let catalog: ConfigurationCatalog
    @ObservationIgnored private let repository: any ConfigurationRepositoryProviding
    var readOnly: Bool { !canManage || record?.published == true || completed }
    var locksStableFields: Bool { replacement || draft.version > 1 }
    init(kind: ConfigurationKind, record: ConfigurationVersion? = nil, replacement: Bool = false,
         catalog: ConfigurationCatalog, canManage: Bool, repository: any ConfigurationRepositoryProviding) {
        self.catalog = catalog; self.canManage = canManage; self.repository = repository; self.replacement = replacement
        if let record {
            var form = ConfigurationDraft(version: record)
            if replacement {
                form.version = record.number + 1
                form.effectiveFrom = record.end
                form.effectiveTo = record.end.addingTimeInterval(86400 * 365)
            } else { self.record = record }
            draft = form
        } else { draft = ConfigurationDraft(kind: kind) }
        saved = self.record != nil
    }
    func save() async {
        guard !readOnly, !isBusy else { return }
        isBusy = true; error = nil; message = nil; validated = false
        defer { isBusy = false }
        do {
            let result = try await repository.save(draft, id: record?.id)
            record = result; draft = ConfigurationDraft(version: result); saved = true
            message = L10n.adminSaved
        } catch { self.error = configurationErrorMessage(error) }
    }
    func validate() async {
        guard !readOnly, !isBusy, saved, let record else { return }
        isBusy = true; error = nil; validated = false; message = nil
        defer { isBusy = false }
        do { try await repository.validate(record); validated = true; message = L10n.adminValidated }
        catch { self.error = configurationErrorMessage(error) }
    }
    func publish() async {
        guard !readOnly, !isBusy, saved, validated, let record else { return }
        isBusy = true; error = nil; message = nil
        defer { isBusy = false }
        do { try await repository.publish(record); completed = true; validated = false; message = L10n.adminPublishedSuccess }
        catch { validated = false; self.error = configurationErrorMessage(error) }
    }
    func accounts(for field: ConfigurationField) -> [ConfigurationAccount] {
        catalog.accounts.filter { account in
            account.currency == draft.currency && account.status == "Active" && account.type == (field == .commissionAccountId ? "Revenue" : "Payable") &&
            (account.partyId == nil || catalog.participants.contains { $0.id == account.partyId && $0.status == "Active" })
        }
    }
}

@MainActor @Observable final class ParticipantCreationViewModel {
    let id = UUID()
    var name = ""
    var payoutEligible = true
    private(set) var isBusy = false
    private(set) var result: ConfigurationParticipant?
    private(set) var error: String?
    private(set) var submitted: RegisterParticipant?
    private let canManage: Bool
    private let repository: any ConfigurationRepositoryProviding
    init(canManage: Bool, repository: any ConfigurationRepositoryProviding) { self.canManage = canManage; self.repository = repository }
    func create() async {
        guard canManage, !isBusy, result == nil else { return }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { error = ConfigurationFormError.invalid(L10n.adminName).localizedDescription; return }
        let request = submitted ?? RegisterParticipant(id: id, name: trimmed, payoutEligible: payoutEligible)
        submitted = request; isBusy = true; error = nil
        defer { isBusy = false }
        do { result = try await repository.register(request) }
        catch {
            self.error = configurationErrorMessage(error)
            // A definitive rejection permits correction; uncertain transport results retain the exact request for safe retries.
            if case APIError.rejected(let status, _, _) = error, (400...499).contains(status), status != 409 { submitted = nil }
        }
    }
}
