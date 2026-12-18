import Combine
import ForecastEngine
import SwiftUI
import UIKit

/// What sits on top of the keyboard while anything is being typed: a short summary and the action that finishes
/// it, plus a button to put the keyboard away, so the keyboard never has to be put away to finish
/// (Seth's pick, option B, 17 Dec 2026). A rule for every box that brings up the keyboard (Seth, 18 Dec 2026).
///
/// A screen hosts it with `keyboardStripHost()`; a form fills it with `keyboardStrip(_:save:)`. It shows only
/// while the keyboard is up, so a form's own Done or Save is the one in view the rest of the time.
@Observable
final class KeyboardStrip {
    struct Content {
        var owner: UUID
        var line: Line
        var save: () -> Void
        /// Only while the line allows it (the check-in's balance).
        var flipSign: (() -> Void)?
        var hide: () -> Void
    }

    /// Everything the strip shows, compared to know when to redraw.
    struct Line: Equatable {
        /// "Safe to spend will be", or what is being edited.
        var heading: String
        var detail: String
        var amount: Cents?
        var action: String = "Done"
        var actionID: String = "strip-done"
        var canSave: Bool
        var canFlipSign = false
    }

    var content: Content?

    /// Puts away whatever keyboard is up, in any form.
    static func hideKeyboard() {
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    }
}

extension View {
    /// Gives this screen a keyboard strip. Forms inside it fill it with `keyboardStrip(_:save:)`.
    func keyboardStripHost() -> some View { modifier(KeyboardStripHost()) }

    /// Shows `line` on the keyboard while this form is on screen and the keyboard is up.
    func keyboardStrip(_ line: KeyboardStrip.Line, save: @escaping () -> Void,
                       flipSign: (() -> Void)? = nil, hide: (() -> Void)? = nil) -> some View {
        modifier(KeyboardStripPublisher(line: line, save: save, flipSign: flipSign, hide: hide))
    }
}

private struct KeyboardStripHost: ViewModifier {
    @State private var strip = KeyboardStrip()
    @State private var keyboardUp = false

    func body(content: Content) -> some View {
        content
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if keyboardUp, let shown = strip.content { KeyboardStripView(content: shown) }
            }
            .environment(strip)
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillShowNotification)) { _ in keyboardUp = true }
            .onReceive(NotificationCenter.default.publisher(for: UIResponder.keyboardWillHideNotification)) { _ in keyboardUp = false }
    }
}

private struct KeyboardStripPublisher: ViewModifier {
    let line: KeyboardStrip.Line
    let save: () -> Void
    let flipSign: (() -> Void)?
    let hide: (() -> Void)?
    @Environment(KeyboardStrip.self) private var strip
    @State private var owner = UUID()

    func body(content: Content) -> some View {
        content
            .onChange(of: line, initial: true) { _, line in publish(line) }
            .onDisappear {
                // Another form may have taken the strip since; leave its line alone.
                if strip.content?.owner == owner { strip.content = nil }
            }
    }

    private func publish(_ line: KeyboardStrip.Line) {
        strip.content = KeyboardStrip.Content(
            owner: owner, line: line, save: save,
            flipSign: line.canFlipSign ? flipSign : nil,
            hide: hide ?? { KeyboardStrip.hideKeyboard() }
        )
    }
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
                        Text(content.line.heading).font(.subheadline).lineLimit(1)
                        Text(content.line.detail).font(.footnote).foregroundStyle(theme.secondary).lineLimit(2)
                    }
                    Spacer(minLength: 0)
                    if let amount = content.line.amount {
                        Amount(cents: max(.zero, amount)).font(.title2.bold())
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
                Button(content.line.action, action: content.save)
                    .buttonStyle(MainButtonStyle())
                    .disabled(!content.line.canSave)
                    .accessibilityIdentifier(content.line.actionID)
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
