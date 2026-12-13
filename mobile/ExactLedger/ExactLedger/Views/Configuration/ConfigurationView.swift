import SwiftUI

struct ConfigurationView: View {
    @Environment(\.ledgerTheme) private var theme
    @State private var viewModel: ConfigurationViewModel
    @State private var editor: ConfigurationEditorViewModel?
    @State private var participant: ParticipantCreationViewModel?
    init(user: AuthenticatedUser, repository: any ConfigurationRepositoryProviding) {
        _viewModel = State(initialValue: ConfigurationViewModel(user: user, repository: repository))
    }
    var body: some View {
        List {
            if viewModel.isLoading { ProgressView(L10n.adminBusy) }
            if let error = viewModel.error {
                Section { Text(error).foregroundStyle(.red); Button(L10n.adminReload) { Task { await viewModel.load() } } }
            }
            if viewModel.access.canRead {
                ForEach(ConfigurationKind.allCases) { kind in
                    Section(kind.title) {
                        if viewModel.access.canManage {
                            Button(kind == .rule ? L10n.adminNewRule : L10n.adminNewProfile) {
                                editor = ConfigurationEditorViewModel(kind: kind, catalog: viewModel.catalog, canManage: true, repository: viewModel.repository)
                            }.disabled(viewModel.isLoading || viewModel.error != nil)
                        }
                        ForEach(viewModel.catalog.versions.filter { $0.kind == kind }.sorted { $0.title == $1.title ? $0.number > $1.number : $0.title < $1.title }) { record in
                            VStack(alignment: .leading, spacing: 8) {
                                Button {
                                    editor = ConfigurationEditorViewModel(kind: kind, record: record, catalog: viewModel.catalog, canManage: viewModel.access.canManage, repository: viewModel.repository)
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(record.title).font(.headline)
                                        Text(L10n.adminVersion + " " + String(record.number) + " · " + (record.published ? L10n.adminPublished : L10n.adminDraft)).font(.subheadline)
                                        Text(record.start.formatted(date: .abbreviated, time: .shortened) + " – " + record.end.formatted(date: .abbreviated, time: .shortened)).font(.caption)
                                    }.foregroundStyle(theme.ink)
                                }.buttonStyle(.plain)
                                if canReplace(record) {
                                    Button(L10n.adminReplace) {
                                        editor = ConfigurationEditorViewModel(kind: kind, record: record, replacement: true, catalog: viewModel.catalog, canManage: true, repository: viewModel.repository)
                                    }.font(.subheadline).disabled(viewModel.isLoading || viewModel.error != nil)
                                }
                            }.padding(.vertical, 4)
                        }
                    }
                }
                Section(L10n.adminParticipants) {
                    if viewModel.access.canManage {
                        Button(L10n.adminCreateParticipant) { participant = ParticipantCreationViewModel(canManage: true, repository: viewModel.repository) }
                    }
                    ForEach(viewModel.catalog.participants) { party in
                        VStack(alignment: .leading) {
                            Text(party.name)
                            Text(party.id.uuidString).font(.caption).textSelection(.enabled)
                            Text(L10n.displayValue(party.status)).font(.caption)
                        }
                    }
                }
            }
        }
        .scrollContentBackground(.hidden).background(theme.background).foregroundStyle(theme.ink)
        .navigationTitle(L10n.adminTitle)
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .sheet(isPresented: Binding(get: { editor != nil }, set: { if !$0 { editor = nil } }), onDismiss: { Task { await viewModel.load() } }) {
            if let editor { NavigationStack { ConfigurationEditorView(viewModel: editor) } }
        }
        .sheet(isPresented: Binding(get: { participant != nil }, set: { if !$0 { participant = nil } }), onDismiss: { Task { await viewModel.load() } }) {
            if let participant { NavigationStack { ParticipantCreationView(viewModel: participant) } }
        }
    }
    private func canReplace(_ record: ConfigurationVersion) -> Bool {
        guard viewModel.access.canManage, record.published else { return false }
        return !viewModel.catalog.versions.contains { $0.kind == record.kind && $0.stableID == record.stableID && $0.number > record.number }
    }
}

struct ParticipantCreationView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: ParticipantCreationViewModel
    var body: some View {
        Form {
            Section {
                Text(L10n.adminParticipantHelp).font(.caption)
                LabeledContent(L10n.beneficiaryID, value: viewModel.id.uuidString).textSelection(.enabled)
                TextField(L10n.adminName, text: $viewModel.name)
                Toggle(L10n.adminPayoutEligible, isOn: $viewModel.payoutEligible)
            }.disabled(viewModel.isBusy || viewModel.submitted != nil || viewModel.result != nil)
            if let error = viewModel.error { Text(error).foregroundStyle(.red) }
            if viewModel.result != nil { Text(L10n.adminParticipantCreated) }
            else { Button(L10n.adminCreate) { Task { await viewModel.create() } }.disabled(viewModel.isBusy) }
            if viewModel.isBusy { ProgressView(L10n.adminBusy) }
        }
        .navigationTitle(L10n.adminCreateParticipant)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L10n.close) { dismiss() }.disabled(viewModel.isBusy) } }
        .interactiveDismissDisabled(viewModel.isBusy)
    }
}
