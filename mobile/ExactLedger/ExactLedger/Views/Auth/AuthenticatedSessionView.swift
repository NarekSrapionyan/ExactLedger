import SwiftUI

/// Account sheet opened from Overview.
struct AuthenticatedSessionView: View {
    @Environment(\.dismiss) private var dismiss
    let session: AuthSession
    let signOut: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Label("Signed in", systemImage: "checkmark.shield").font(.title2.bold())
                    Text(session.user.username).font(.title.bold())
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Your access").font(.headline)
                        ForEach(session.user.roles, id: \.self) { role in
                            Text(role).font(.body.monospaced())
                        }
                    }
                    Text("Access and permissions are managed by your organization administrator.")
                        .font(.subheadline)
                        .foregroundStyle(LedgerTheme.secondary)
                    Button("Sign out", action: signOut).buttonStyle(LedgerPrimaryButtonStyle())
                }
                .padding(24)
                .frame(maxWidth: 460, alignment: .leading)
                .frame(maxWidth: .infinity)
            }
            .background(LedgerTheme.background)
            .navigationTitle("ExactLedger")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
    }
}
