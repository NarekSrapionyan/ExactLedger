import SwiftUI

/// Lightweight native illustration; no remote image request or dependency at runtime.
struct HolidayWelcome: View {
    @Environment(\.ledgerTheme) private var theme
    var body: some View {
        HStack(spacing: 18) {
            ZStack {
                Circle().fill(theme.accent.opacity(0.08)).frame(width: 94, height: 94)
                Ellipse().fill(theme.holly).frame(width: 66, height: 48).offset(y: 24)
                Ellipse().fill(Color.white).frame(width: 54, height: 54).offset(y: 6)
                Ellipse().fill(Color(red: 0.96, green: 0.79, blue: 0.66)).frame(width: 40, height: 30).offset(y: -4)
                Capsule().fill(theme.holly).frame(width: 49, height: 28).rotationEffect(.degrees(-12)).offset(y: -28)
                Capsule().fill(.white).frame(width: 54, height: 10).offset(y: -17)
                Circle().fill(.white).frame(width: 14, height: 14).offset(x: 26, y: -32)
                HStack(spacing: 11) { Circle(); Circle() }.frame(width: 19, height: 4).foregroundStyle(Color.black).offset(y: -6)
                RoundedRectangle(cornerRadius: 3).fill(theme.accent).frame(width: 46, height: 30).rotationEffect(.degrees(-8)).offset(x: 12, y: 30)
                Image(systemName: "checkmark").font(.caption.bold()).foregroundStyle(theme.onAccent).offset(x: 12, y: 30)
            }.frame(width: 100, height: 108).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(L10n.holidayEdition).font(.system(.title3, design: .serif, weight: .semibold))
                Text(L10n.aLittleSeasonalWarmthForYourLedger).font(.subheadline).foregroundStyle(theme.secondary)
            }
        }.padding(12).frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.surface, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.outline, lineWidth: 0.5))
    }
}

struct HolidaySnowfall: View {
    @Environment(\.ledgerTheme) private var theme
    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 20)) { timeline in
            Canvas { context, size in
                let time = timeline.date.timeIntervalSinceReferenceDate
                for index in 0..<18 {
                    let speed = Double(14 + index % 5 * 4)
                    let y = (time * speed + Double(index * 79)).truncatingRemainder(dividingBy: size.height + 24) - 12
                    let x = size.width * Double((index * 47 + 13) % 100) / 100 + sin(time / 3 + Double(index)) * 8
                    let flake = Text("❄").font(.system(size: CGFloat(10 + index % 4 * 2))).foregroundColor(theme.accent.opacity(0.17))
                    context.draw(flake, at: CGPoint(x: x, y: y))
                }
            }
        }.allowsHitTesting(false).accessibilityHidden(true)
    }
}
