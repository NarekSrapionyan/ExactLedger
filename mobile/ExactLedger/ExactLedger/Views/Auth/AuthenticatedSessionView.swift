import SwiftUI

/// Account sheet opened from Overview.
struct AuthenticatedSessionView: View {
    @Environment(\.ledgerTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    let session: AuthSession
    let signOut: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Label(L10n.signedIn, systemImage: "checkmark.shield").font(.title2.bold())
                    Text(session.user.username).font(.title.bold())
                    VStack(alignment: .leading, spacing: 12) {
                        Text(L10n.yourAccess).font(theme.headline)
                        ForEach(session.user.roles, id: \.self) { role in
                            Text(L10n.displayValue(role)).font(.body.monospaced())
                        }
                    }
                    Text(L10n.accessAndPermissionsAreManagedByYourOrganizationAdministrator)
                        .font(.subheadline)
                        .foregroundStyle(theme.secondary)
                    NavigationLink { SettingsView() } label: { Label(L10n.settings, systemImage: "gearshape") }
                    Button(L10n.signOut, action: signOut).buttonStyle(LedgerPrimaryButtonStyle())
                }
                .padding(24)
                .frame(maxWidth: 460, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(theme.background)
            .navigationTitle(L10n.exactledger)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button(L10n.done) { dismiss() } }
            }
        }
    }
}
