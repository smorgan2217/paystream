import Palette
import SwiftUI

/// A palette as SwiftUI colors.
struct Theme: Equatable {
    let palette: Palette

    private static func color(_ hex: UInt32) -> Color {
        Color(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }

    var background: Color { Self.color(palette.background) }
    var card: Color { Self.color(palette.card) }
    var note: Color { Self.color(palette.note) }
    var field: Color { Self.color(palette.field) }
    var ink: Color { Self.color(palette.ink) }
    var secondary: Color { Self.color(palette.secondary) }
    var line: Color { Self.color(palette.line) }
    var edge: Color { Self.color(palette.edge) }
    var accent: Color { Self.color(palette.accent) }
    var onAccent: Color { Self.color(palette.onAccent) }
    var tint: Color { Self.color(palette.tint) }
    var onTint: Color { Self.color(palette.onTint) }
    var good: Color { Self.color(palette.good) }
    var onGood: Color { Self.color(palette.onGood) }
    var attention: Color { Self.color(palette.attention) }
    var bad: Color { Self.color(palette.bad) }
}

extension EnvironmentValues {
    @Entry var theme = Theme(palette: .light)
}

/// Puts the chosen theme around everything.
struct Themed<Content: View>: View {
    let appearance: Appearance
    @ViewBuilder let content: Content
    // While nothing is forced on it, this is the iPhone's own setting.
    @Environment(\.colorScheme) private var phone

    var body: some View {
        let theme = Theme(palette: appearance.palette(phoneIsDark: phone == .dark))
        content
            .environment(\.theme, theme)
            .foregroundStyle(theme.ink)
            .preferredColorScheme(appearance.matchesPhone ? nil : (theme.palette.isDark ? .dark : .light))
    }
}
