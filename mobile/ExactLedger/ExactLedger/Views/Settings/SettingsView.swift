import SwiftUI

struct SettingsView: View {
    @Environment(\.ledgerTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("appearance.holidayEdition") private var holiday = false
    @AppStorage("appearance.snowfall") private var snow = true
    var body: some View {
        Form {
            Section {
                Toggle(isOn: $holiday) { Label(L10n.holidayEdition, systemImage: "gift") }
                    .accessibilityIdentifier("settings.holidayEdition")
                if holiday {
                    Toggle(isOn: $snow) { Label(L10n.snowfall, systemImage: "snowflake") }
                        .accessibilityIdentifier("settings.snowfall")
                    if reduceMotion { Text(L10n.snowfallAnimationIsPausedWhileReduceMotionIsEnabled).font(.footnote) }
                }
            } header: { Text(L10n.appearance) } footer: {
                Text(L10n.useTheHolidayPaletteAndSeasonalIllustrationsThroughoutExactLedgerYourSelectionIsSavedOnThi)
            }.listRowBackground(theme.surface)
        }
        .scrollContentBackground(.hidden).background(theme.background).foregroundStyle(theme.ink)
        .navigationTitle(L10n.settings).tint(theme.accent)
    }
}

struct HolidayModeButton: View {
    @Environment(\.ledgerTheme) private var theme
    @AppStorage("appearance.holidayEdition") private var holiday = false
    var body: some View {
        Button { holiday.toggle() } label: {
            Label(holiday ? L10n.holidayOn : L10n.holidayEdition, systemImage: "gift")
                .font(.subheadline.weight(.semibold)).padding(.horizontal, 12).frame(minHeight: 44)
                .background(theme.accent.opacity(0.1), in: Capsule())
        }
        .foregroundStyle(theme.accent).accessibilityLabel(L10n.holidayEdition)
        .accessibilityValue(holiday ? L10n.on : L10n.off).accessibilityHint(L10n.doubleTapToSwitchAppearance)
        .accessibilityIdentifier("auth.holidayEdition")
    }
}
