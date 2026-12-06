import SwiftUI

enum LedgerTheme {
    static let background = Color("LedgerBackground")
    static let surface = Color("LedgerSurface")
    static let ink = Color("LedgerInk")
    static let secondary = Color("LedgerSecondary")
    static let accent = Color("LedgerAccent")
    static let onAccent = Color("LedgerOnAccent")
    static let outline = Color("LedgerOutline")
    static let error = Color("LedgerError")
}

struct LedgerPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(LedgerTheme.onAccent)
            .background(LedgerTheme.accent.opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}
