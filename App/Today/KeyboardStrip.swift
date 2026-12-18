import ForecastEngine
import SwiftUI

/// What an open check-in shows on top of the keyboard: the new safe to spend and Save, so the keyboard
/// never has to be put away to finish (Seth's pick, option B, 17 Dec 2026).
@Observable
final class KeyboardStrip {
    struct Content {
        var safe: Cents?
        /// The line under "Safe to spend will be".
        var detail: String
        var canSave: Bool
        var save: () -> Void
        /// Only while the balance is being typed.
        var flipSign: (() -> Void)?
        var hide: () -> Void
    }

    var content: Content?
}

struct KeyboardStripView: View {
    let content: KeyboardStrip.Content
    @Environment(\.theme) private var theme
    @Environment(\.dynamicTypeSize) private var textSize
    @ScaledMetric private var square = 50

    private var side: CGFloat { textSize.isAccessibilitySize ? 50 : square }

    var body: some View {
        VStack(spacing: 10) {
            // At the largest text sizes the keyboard leaves little room, so the strip keeps only its buttons;
            // the same figures are in the card.
            if !textSize.isAccessibilitySize {
                Flexible(spacing: 4) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Safe to spend will be").font(.subheadline)
                    Text(content.detail).font(.footnote).foregroundStyle(theme.secondary)
                }
                Spacer(minLength: 0)
                if let safe = content.safe {
                    Amount(cents: max(.zero, safe)).font(.title2.bold())
                }
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("strip-result")
            }
            HStack(spacing: 8) {
                if let flip = content.flipSign {
                    Button(action: flip) { Image(systemName: "plus.forwardslash.minus").frame(width: side, height: side) }
                        .buttonStyle(TintedSquareStyle())
                        .accessibilityLabel("Below zero")
                }
                Button("Save check-in", action: content.save)
                    .buttonStyle(MainButtonStyle())
                    .disabled(!content.canSave)
                    .accessibilityIdentifier("strip-save")
                Button(action: content.hide) { Image(systemName: "keyboard.chevron.compact.down").frame(width: side, height: side) }
                    .buttonStyle(TintedSquareStyle())
                    .accessibilityLabel("Hide keyboard")
                    .accessibilityIdentifier("hide-keyboard")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(theme.card)
        .overlay(alignment: .top) { Rectangle().fill(theme.line).frame(height: 1) }
    }
}

private struct TintedSquareStyle: ButtonStyle {
    @Environment(\.theme) private var theme

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.title3.weight(.semibold))
            .foregroundStyle(theme.onTint)
            .background(theme.tint.opacity(configuration.isPressed ? 0.7 : 1), in: .rect(cornerRadius: 14))
            .contentShape(.rect)
    }
}
