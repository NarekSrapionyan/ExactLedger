import Foundation
import Observation

@MainActor @Observable final class ClearingViewModel {
    var businessDate = Date()
    var currency: LedgerCurrency = .usd
    private(set) var batches: [ClearingBatch] = []
    private(set) var isBusy = false
    private(set) var hasMore = false
    private(set) var loaded = false
    private(set) var error: String?
    private(set) var message: String?
    private(set) var pending: PrepareClearingRequest?
    let access: ClearingAccess
    let repository: any ClearingRepositoryProviding
    @ObservationIgnored private let balancesChanged: () -> Void
    init(user: AuthenticatedUser, repository: any ClearingRepositoryProviding, balancesChanged: @escaping () -> Void) {
        access = ClearingAccess(user: user); self.repository = repository; self.balancesChanged = balancesChanged
    }
    func load(more: Bool = false) async {
        guard access.canRun, !isBusy else { return }
        isBusy = true; error = nil
        defer { isBusy = false }
        do {
            let page = try await repository.list(offset: more ? batches.count : 0)
            try Task.checkCancellation()
            guard Set(page.map(\.id)).count == page.count else { throw APIError.invalidResponse }
            if more && !Set(batches.map(\.id)).isDisjoint(with: page.map(\.id)) { throw APIError.invalidResponse }
            batches = more ? batches + page : page; hasMore = page.count == 50; loaded = true
        } catch is CancellationError { }
        catch { self.error = clearingErrorMessage(error) }
    }
    func prepare() async {
        guard access.canRun, !isBusy else { return }
        let formatter = DateFormatter(); formatter.locale = Locale(identifier: "en_US_POSIX"); formatter.timeZone = TimeZone(secondsFromGMT: 0); formatter.dateFormat = "yyyy-MM-dd"
        let request = pending ?? PrepareClearingRequest(businessDate: formatter.string(from: businessDate), currency: currency)
        pending = request; isBusy = true; error = nil; message = nil
        defer { isBusy = false }
        do {
            if let prepared = try await repository.prepare(request) {
                let batch = prepared.batch
                batches.removeAll { $0.id == batch.id }; batches.insert(batch, at: 0)
                message = prepared.created ? L10n.clearingPreparedMessage : L10n.clearingPreparedExisting
                balancesChanged()
            } else { message = L10n.clearingNothingToPrepare }
            pending = nil
            batches = try await repository.list(offset: 0); hasMore = batches.count == 50; loaded = true
        } catch {
            self.error = clearingErrorMessage(error)
            if (error as? APIError)?.isDefinitiveRejection == true { pending = nil }
        }
    }
}

@MainActor @Observable final class ClearingDetailViewModel {
    let id: UUID
    let access: ClearingAccess
    private(set) var batch: ClearingBatch?
    private(set) var payout: CSVArtifact?
    private(set) var statement: CSVArtifact?
    private(set) var confirmationPending = false
    private(set) var isBusy = false
    private(set) var error: String?
    private(set) var message: String?
    @ObservationIgnored private let repository: any ClearingRepositoryProviding
    @ObservationIgnored private let balancesChanged: () -> Void
    @ObservationIgnored private let batchChanged: () -> Void
    init(id: UUID, access: ClearingAccess, repository: any ClearingRepositoryProviding, balancesChanged: @escaping () -> Void, batchChanged: @escaping () -> Void = {}) {
        self.id = id; self.access = access; self.repository = repository; self.balancesChanged = balancesChanged; self.batchChanged = batchChanged
    }
    func load() async {
        guard access.canRun, !isBusy else { return }
        isBusy = true; error = nil
        defer { isBusy = false }
        do {
            let result = try await repository.read(id: id)
            batch = result
            if result.state == .confirmed {
                confirmationPending = false
                balancesChanged()
            }
        } catch { self.error = clearingErrorMessage(error) }
    }
    func exportPayout() async {
        guard access.canRun, batch != nil, !isBusy else { return }
        isBusy = true; error = nil; message = nil
        defer { isBusy = false }
        do {
            let exported = try await repository.export(id: id)
            batch = exported
            batchChanged()
            payout = try await repository.payout(exported)
            message = L10n.clearingExportOnly
        } catch { self.error = clearingErrorMessage(error) }
    }
    func generateStatement() async {
        guard access.canConfirm, batch?.state == .exported, !isBusy, !confirmationPending else { return }
        isBusy = true; error = nil; message = nil
        defer { isBusy = false }
        do { statement = try await repository.statement(id: id) }
        catch { self.error = clearingErrorMessage(error) }
    }
    func submitMismatchDemo() async {
        guard access.canConfirm, let batch, batch.state == .exported, let statement, !isBusy, !confirmationPending else { return }
        isBusy = true; error = nil; message = nil
        defer { isBusy = false }
        do {
            let altered = try statement.mismatchedForDemo()
            let result = try await repository.confirm(batch, statement: altered)
            self.batch = result
            balancesChanged(); batchChanged()
            error = L10n.clearingMismatchDemoAccepted
        } catch {
            self.error = clearingErrorMessage(error)
            if case APIError.rejected(_, let problem, _) = error, problem?.code == "STATEMENT_MISMATCH" {
                message = L10n.clearingMismatchDemoRejected
                if let fresh = try? await repository.read(id: id) { self.batch = fresh }
            }
        }
    }
    func confirm() async {
        guard access.canConfirm, let batch, batch.state == .exported, let statement, !isBusy else { return }
        isBusy = true; confirmationPending = true; error = nil; message = nil
        defer { isBusy = false }
        do {
            self.batch = try await repository.confirm(batch, statement: statement)
            confirmationPending = false
            message = L10n.clearingConfirmedMessage
            balancesChanged(); batchChanged()
        } catch {
            self.error = clearingErrorMessage(error)
            // After an uncertain result keep the exact bytes: the server treats a matching retry as the same confirmation.
            if (error as? APIError)?.isDefinitiveRejection == true { confirmationPending = false }
        }
    }
}
