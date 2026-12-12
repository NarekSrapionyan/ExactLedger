import SwiftUI

struct LedgerTheme {
    var holiday = false
    var background: Color { Color(holiday ? "HolidayBackground" : "LedgerBackground") }
    var surface: Color { Color(holiday ? "HolidaySurface" : "LedgerSurface") }
    var ink: Color { Color(holiday ? "HolidayInk" : "LedgerInk") }
    var secondary: Color { Color(holiday ? "HolidaySecondary" : "LedgerSecondary") }
    var accent: Color { Color(holiday ? "HolidayAccent" : "LedgerAccent") }
    var onAccent: Color { Color(holiday ? "HolidayOnAccent" : "LedgerOnAccent") }
    var outline: Color { Color(holiday ? "HolidayOutline" : "LedgerOutline") }
    var warning: Color { Color(holiday ? "HolidayWarning" : "LedgerWarning") }
    var holly: Color { Color("HolidayHolly") }
    var error: Color { Color("LedgerError") }
    var headline: Font { .system(.headline, design: holiday ? .serif : .default, weight: .semibold) }
    var title: Font { .system(.largeTitle, design: holiday ? .serif : .default, weight: .bold) }
}
private struct LedgerThemeKey: EnvironmentKey {
    static let defaultValue = LedgerTheme()
}
extension EnvironmentValues {
    var ledgerTheme: LedgerTheme {
        get { self[LedgerThemeKey.self] }
        set { self[LedgerThemeKey.self] = newValue }
    }
}

struct LedgerPrimaryButtonStyle: ButtonStyle {
    @Environment(\.ledgerTheme) private var theme
    @Environment(\.isEnabled) private var isEnabled
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.body.weight(.semibold))
            .frame(maxWidth: .infinity, minHeight: 50)
            .foregroundStyle(theme.onAccent)
            .background(theme.accent.opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.45))
            .clipShape(RoundedRectangle(cornerRadius: 10))
    }
}

struct LedgerAppearance: ViewModifier {
    @AppStorage("appearance.holidayEdition") private var holiday = false
    @AppStorage("appearance.snowfall") private var snow = true
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    func body(content: Content) -> some View {
        content
            .overlay {
                if holiday && snow && !reduceMotion && scenePhase == .active { HolidaySnowfall() }
            }
            .environment(\.ledgerTheme, LedgerTheme(holiday: holiday))
            .tint(LedgerTheme(holiday: holiday).accent)
    }
}
