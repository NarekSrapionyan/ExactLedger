import SwiftUI

struct SignInView: View {
    @Environment(\.ledgerTheme) private var theme
    @Bindable var viewModel: AuthViewModel
    @State private var showsPassword = false
    @FocusState private var focusedField: Field?
    private enum Field { case username, password }

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ViewThatFits(in: .horizontal) {
                        HStack { wordmark; Spacer(); HolidayModeButton() }
                        VStack(alignment: .leading, spacing: 12) { wordmark; HolidayModeButton() }
                    }.padding(.top, 20)
                    Spacer(minLength: theme.holiday ? 24 : 56)
                    if theme.holiday { HolidayWelcome().padding(.bottom, 24) }
                    VStack(alignment: .leading, spacing: 24) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(L10n.signInToYourLedger)
                                .font(theme.title)
                                .accessibilityAddTraits(.isHeader)
                            Text(L10n.enterYourExternallyProvisionedCredentialsToContinue)
                                .font(.subheadline)
                                .foregroundStyle(theme.secondary)
                        }
                        form
                    }
                    Spacer(minLength: 64)
                    Text(L10n.accessAndPermissionsAreManagedByYourOrganizationAdministrator)
                        .font(.footnote)
                        .foregroundStyle(theme.secondary)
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
        .background(theme.background)
        .foregroundStyle(theme.ink)
        .tint(theme.accent)
        .onChange(of: viewModel.isSigningIn) { _, signingIn in
            if signingIn { showsPassword = false }
        }
    }

    private var wordmark: some View {
        HStack(spacing: 10) {
            Image(systemName: theme.holiday ? "tree.fill" : "building.columns")
                .font(.title3.weight(.semibold))
                .foregroundStyle(theme.onAccent)
                .frame(width: 36, height: 36)
                .background(theme.accent, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityHidden(true)
            Text(L10n.exactledger).font(theme.headline)
        }
    }

    private var form: some View {
        VStack(alignment: .leading, spacing: 20) {
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.username).font(.subheadline.weight(.semibold))
                TextField(L10n.enterYourUsername, text: $viewModel.username)
                    .textContentType(.username)
                    .autocorrectionDisabled()
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .submitLabel(.next)
                    .focused($focusedField, equals: .username)
                    .onSubmit { focusedField = .password }
                    .accessibilityLabel(L10n.username)
                    .accessibilityIdentifier("auth.username")
                    .modifier(AuthFieldStyle())
            }
            VStack(alignment: .leading, spacing: 8) {
                Text(L10n.password).font(.subheadline.weight(.semibold))
                HStack(spacing: 8) {
                    Group {
                        if showsPassword {
                            TextField(L10n.enterYourPassword, text: $viewModel.password)
                        } else {
                            SecureField(L10n.enterYourPassword, text: $viewModel.password)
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
                    .accessibilityLabel(L10n.password)
                    .accessibilityIdentifier("auth.password")
                    Button {
                        showsPassword.toggle()
                        focusedField = .password
                    } label: {
                        Image(systemName: showsPassword ? "eye.slash" : "eye")
                            .frame(minWidth: 44, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(theme.secondary)
                    .accessibilityLabel(showsPassword ? L10n.hidePassword : L10n.showPassword)
                }
                .modifier(AuthFieldStyle(verticalPadding: 2))
            }
            if let message = viewModel.message {
                Label(message, systemImage: "exclamationmark.circle")
                    .font(.subheadline)
                    .foregroundStyle(theme.error)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("auth.error")
            }
            Button(action: submit) {
                HStack(spacing: 10) {
                    if viewModel.isSigningIn { ProgressView().tint(theme.onAccent) }
                    Text(viewModel.isSigningIn ? L10n.signingIn : L10n.signIn)
                }
            }
            .buttonStyle(LedgerPrimaryButtonStyle())
            .disabled(!viewModel.canSignIn)
            .accessibilityIdentifier("auth.signIn")
        }
        .textFieldStyle(.plain)
        .disabled(viewModel.isSigningIn)
        .padding(16)
        .background(theme.surface, in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.outline, lineWidth: 0.5))
    }

    private func submit() {
        guard viewModel.canSignIn else { return }
        focusedField = nil
        Task { await viewModel.signIn() }
    }
}

private struct AuthFieldStyle: ViewModifier {
    @Environment(\.ledgerTheme) private var theme
    var verticalPadding: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 12)
            .padding(.vertical, verticalPadding)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(theme.outline, lineWidth: 1))
    }
}
