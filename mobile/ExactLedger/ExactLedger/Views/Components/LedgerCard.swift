import SwiftUI

extension View {
    func ledgerCard() -> some View {
        padding(16).frame(maxWidth: .infinity, alignment: .leading)
            .background(LedgerTheme.surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(LedgerTheme.outline, lineWidth: 0.5))
    }
}
