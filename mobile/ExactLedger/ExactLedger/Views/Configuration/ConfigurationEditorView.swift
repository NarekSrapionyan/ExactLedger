import SwiftUI

struct ConfigurationEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: ConfigurationEditorViewModel
    var body: some View {
        Form {
            if viewModel.record?.published == true { Text(L10n.adminReadOnly).font(.caption) }
            if viewModel.replacement { Text(L10n.adminReplacementHelp).font(.caption) }
            Group {
                Section {
                    LabeledContent(L10n.adminStableID, value: viewModel.draft.stableID.uuidString).textSelection(.enabled)
                    LabeledContent(L10n.adminVersion, value: String(viewModel.draft.version))
                    Picker(L10n.adminCurrency, selection: $viewModel.draft.currency) {
                        ForEach(LedgerCurrency.allCases) { Text($0.rawValue).tag($0) }
                    }.disabled(viewModel.locksStableFields)
                    Picker(L10n.adminRounding, selection: $viewModel.draft.roundingMode) {
                        ForEach(["HalfEven", "HalfAwayFromZero", "TowardZero"], id: \.self) { Text(L10n.displayValue($0)).tag($0) }
                    }
                    Toggle(L10n.adminSynthetic, isOn: $viewModel.draft.isSynthetic)
                    Text(L10n.adminRateHelp).font(.caption)
                }
                Section(viewModel.draft.kind.title) {
                    ForEach(viewModel.draft.fields) { field in fieldView(field) }
                }
                Section {
                    DatePicker(L10n.adminStart, selection: $viewModel.draft.effectiveFrom).disabled(viewModel.locksStableFields)
                    DatePicker(L10n.adminEnd, selection: $viewModel.draft.effectiveTo)
                    Text(L10n.adminPeriodHelp).font(.caption)
                }.environment(\.timeZone, TimeZone(secondsFromGMT: 0)!)
                Section(L10n.adminFixtures) {
                    Text(L10n.adminFixtureHelp).font(.caption)
                    ForEach($viewModel.draft.fixtures) { $fixture in
                        VStack(alignment: .leading, spacing: 12) {
                            ForEach(viewModel.draft.fixtureFields) { field in
                                VStack(alignment: .leading) {
                                    Text(field.title).font(.caption)
                                    TextField(field.title, text: Binding(get: { fixture.values[field, default: ""] }, set: { fixture.values[field] = $0 }))
                                        .textInputAutocapitalization(.never).autocorrectionDisabled()
                                }
                            }
                            if !viewModel.readOnly {
                                Button(L10n.adminRemoveFixture, role: .destructive) { viewModel.draft.fixtures.removeAll { $0.id == fixture.id } }
                                    .disabled(viewModel.draft.fixtures.count <= 1)
                            }
                        }
                    }
                    if !viewModel.readOnly {
                        Button(L10n.adminAddFixture) { viewModel.draft.fixtures.append(ConfigurationFixtureDraft()) }.disabled(viewModel.draft.fixtures.count >= 100)
                    }
                }
            }.disabled(viewModel.readOnly || viewModel.isBusy)
            if let error = viewModel.error { Text(error).foregroundStyle(.red).textSelection(.enabled) }
            if let message = viewModel.message { Text(message).foregroundStyle(.secondary) }
            if viewModel.isBusy { ProgressView(L10n.adminBusy) }
            if !viewModel.readOnly {
                Section {
                    Button(L10n.adminSave) { Task { await viewModel.save() } }
                    Button(L10n.adminValidate) { Task { await viewModel.validate() } }.disabled(!viewModel.saved)
                    Button(L10n.adminPublish) { Task { await viewModel.publish() } }.disabled(!viewModel.validated || !viewModel.saved)
                }.disabled(viewModel.isBusy)
            }
        }
        .navigationTitle(viewModel.draft.kind.title)
        .toolbar { ToolbarItem(placement: .cancellationAction) { Button(L10n.close) { dismiss() }.disabled(viewModel.isBusy) } }
        .interactiveDismissDisabled(viewModel.isBusy)
    }
    private func value(_ field: ConfigurationField) -> Binding<String> {
        Binding(get: { viewModel.draft.values[field, default: ""] }, set: { viewModel.draft.values[field] = $0 })
    }
    @ViewBuilder private func fieldView(_ field: ConfigurationField) -> some View {
        if field.isAccount {
            Picker(field.title, selection: value(field)) {
                Text(L10n.adminSelect).tag("")
                let accounts = viewModel.accounts(for: field)
                let selected = viewModel.draft.values[field, default: ""]
                if !selected.isEmpty && !accounts.contains(where: { $0.id.uuidString == selected }) { Text(selected).tag(selected) }
                ForEach(accounts) { account in Text(account.code + " · " + account.currency.rawValue).tag(account.id.uuidString) }
            }
            if viewModel.accounts(for: field).isEmpty && !viewModel.readOnly { Text(L10n.adminNoAccounts).font(.caption) }
        } else if field == .regionCode {
            Picker(field.title, selection: value(field)) {
                Text(L10n.adminSelect).tag("")
                ForEach(viewModel.catalog.regions) { Text($0.code + " · " + $0.name).tag($0.code) }
            }.disabled(viewModel.locksStableFields)
        } else if field == .deductionTypeCode {
            Picker(field.title, selection: value(field)) {
                Text(L10n.adminSelect).tag("")
                ForEach(viewModel.catalog.types) { Text($0.code + " · " + $0.name).tag($0.code) }
            }.disabled(viewModel.locksStableFields)
        } else {
            VStack(alignment: .leading, spacing: 4) {
                Text(field.title).font(.caption).foregroundStyle(.secondary)
                TextField(field.title, text: value(field), axis: field == .sourceNote ? .vertical : .horizontal)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
            }.disabled(viewModel.locksStableFields && [.clientId, .corporateCode].contains(field))
        }
    }
}
