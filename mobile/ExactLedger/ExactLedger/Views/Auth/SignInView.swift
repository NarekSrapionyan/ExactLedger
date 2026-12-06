import SwiftUI

struct SignInView: View {
    @Bindable var viewModel: AuthViewModel
    @State private var showsPassword = false
    @FocusState private var focusedField: Field?
    private enum Field { case username, password }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    wordmark.padding(.top, 20)
                    Spacer(minLength: 56)
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Sign in to your ledger")
                                .font(.largeTitle.weight(.bold))
                                .accessibilityAddTraits(.isHeader)
                            Text("Enter your externally provisioned credentials to continue.")
                                .font(.subheadline)
                                .foregroundStyle(LedgerTheme.secondary)
                        }
                        form
                    }
                    Spacer(minLength: 64)
                    Text("Access and permissions are managed by your organization administrator.")
                        .font(.footnote)
                        .foregroundStyle(LedgerTheme.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, 24)
                }
                .frame(maxWidth: 460, minHeight: max(0, geometry.size.height - 32))
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(LedgerTheme.background)
        .foregroundStyle(LedgerTheme.ink)
        .tint(LedgerTheme.accent)
        .onChange(of: viewModel.isSigningIn) { _, signingIn in
            if signingIn { showsPassword = false }
        }
    }

    private var wordmark: some View {
        HStack(spacing: 10) {
            Image(systemName: "building.columns")
                .font(.title3.weight(.semibold))
                .foregroundStyle(LedgerTheme.onAccent)
                .frame(width: 36, height: 36)
                .background(LedgerTheme.accent, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            Text("ExactLedger").font(.headline)
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Username").font(.subheadline.weight(.semibold))
                TextField("Enter your username", text: $viewModel.username)
                    .textContentType(.username)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .submitLabel(.next)
                    .focused($focusedField, equals: .username)
                    .onSubmit { focusedField = .password }
                    .accessibilityLabel("Username")
                    .accessibilityIdentifier("auth.username")
                    .modifier(AuthFieldStyle())
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Password").font(.subheadline.weight(.semibold))
                HStack(spacing: 8) {
                    Group {
                        if showsPassword {
                            TextField("Enter your password", text: $viewModel.password)
                        } else {
                            SecureField("Enter your password", text: $viewModel.password)
                        }
                    }
                    .textContentType(.password)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .submitLabel(.go)
                    .focused($focusedField, equals: .password)
                    .onSubmit(submit)
                    .accessibilityLabel("Password")
                    .accessibilityIdentifier("auth.password")
                    Button {
                        showsPassword.toggle()
                        focusedField = .password
                    } label: {
                        Image(systemName: showsPassword ? "eye.slash" : "eye")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(LedgerTheme.secondary)
                    .accessibilityLabel(showsPassword ? "Hide password" : "Show password")
                }
                .modifier(AuthFieldStyle(verticalPadding: 2))
            }
            if let message = viewModel.message {
                Label(message, systemImage: "exclamationmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(LedgerTheme.error)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("auth.error")
            }
            Button(action: submit) {
                HStack(spacing: 10) {
                    if viewModel.isSigningIn { ProgressView().tint(LedgerTheme.onAccent) }
                    Text(viewModel.isSigningIn ? "Signing in…" : "Sign in")
                }
            }
            .buttonStyle(LedgerPrimaryButtonStyle())
            .disabled(!viewModel.canSignIn)
            .accessibilityIdentifier("auth.signIn")
        }
        .textFieldStyle(.plain)
        .disabled(viewModel.isSigningIn)
        .padding(16)
        .background(LedgerTheme.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(LedgerTheme.outline, lineWidth: 0.5))
    }

    private func submit() {
        guard viewModel.canSignIn else { return }
        focusedField = nil
        Task { await viewModel.signIn() }
    }
}

private struct AuthFieldStyle: ViewModifier {
    var verticalPadding: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 12)
            .padding(.vertical, verticalPadding)
            .background(LedgerTheme.surface, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(LedgerTheme.outline, lineWidth: 1))
    }
}
