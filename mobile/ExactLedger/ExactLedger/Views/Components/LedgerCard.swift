import SwiftUI

private struct LedgerCardModifier: ViewModifier {
    @Environment(\.ledgerTheme) private var theme
    func body(content: Content) -> some View {
        content.padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.outline, lineWidth: 0.5))
    }
}
extension View {
    func ledgerCard() -> some View { modifier(LedgerCardModifier()) }
}
