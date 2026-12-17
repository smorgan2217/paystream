import ForecastEngine
import SwiftUI

extension View {
    /// The rounded panel everything sits on.
    func card(padding: CGFloat = 18) -> some View { modifier(CardStyle(padding: padding)) }
}

private struct CardStyle: ViewModifier {
    let padding: CGFloat
    @Environment(\.theme) private var theme

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(theme.card, in: .rect(cornerRadius: 22))
    }
}

/// An amount, read aloud in words.
struct Amount: View {
    let cents: Cents
    var body: some View {
        Text(cents.formatted).monospacedDigit().accessibilityLabel(cents.spoken)
    }
}

/// The one main thing to press on a card.
struct MainButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .multilineTextAlignment(.center)
            .padding(.vertical, 14)
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, minHeight: 52)
            .foregroundStyle(isEnabled ? theme.onAccent : theme.secondary)
            .background(isEnabled ? theme.accent : theme.note, in: .rect(cornerRadius: 16))
            .opacity(configuration.isPressed ? 0.75 : 1)
            .contentShape(.rect)
    }
}

/// A smaller thing to press, in a row.
struct SmallButtonStyle: ButtonStyle {
    @Environment(\.theme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 16)
            .frame(minWidth: 76, minHeight: 44)
            .foregroundStyle(theme.onTint)
            .background(theme.tint, in: .capsule)
            .opacity(configuration.isPressed ? 0.6 : 1)
            .contentShape(.capsule)
    }
}

/// Side by side while there is room, one above the other at the largest text sizes.
struct Flexible<Content: View>: View {
    var spacing: CGFloat = 12
    @ViewBuilder let content: Content
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: spacing))
            : AnyLayout(HStackLayout(alignment: .center, spacing: spacing))
        layout { content }
    }
}
