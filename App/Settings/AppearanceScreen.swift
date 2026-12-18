import SwiftUI

struct AppearanceScreen: View {
    @Environment(Appearance.self) private var appearance
    @Environment(\.theme) private var theme
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Flexible(spacing: 12) {
                    ForEach(ThemeChoice.allCases) { choice in
                        Button { appearance.choose(choice) } label: {
                            Sample(choice: choice, isChosen: choice.palette == theme.palette)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(choice.name)
                        .accessibilityAddTraits(choice.palette == theme.palette ? .isSelected : [])
                        .accessibilityIdentifier("theme-\(choice.rawValue)")
                    }
                }
                .card()

                Toggle(isOn: Bindable(appearance).matchesPhone) {
                    Text("Match iPhone")
                    Text("Light by day, and the dark theme you last chose at night").font(.footnote).foregroundStyle(theme.secondary)
                }
                .tint(theme.good)
                .card()

                Text("Showing \(appearance.current(phoneIsDark: scheme == .dark).name) now")
                    .font(.footnote).foregroundStyle(theme.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 4)
                    .accessibilityIdentifier("showing-theme")
            }
            .padding(16)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .background(theme.background)
        .navigationTitle("Appearance")
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: theme)
    }
}

/// A small picture of a theme in its own colors.
private struct Sample: View {
    let choice: ThemeChoice, isChosen: Bool
    @Environment(\.theme) private var theme

    var body: some View {
        let own = Theme(palette: choice.palette)
        VStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 7) {
                Capsule().fill(own.ink).frame(width: 52, height: 9)
                RoundedRectangle(cornerRadius: 9).fill(own.card)
                    .overlay { RoundedRectangle(cornerRadius: 9).strokeBorder(own.line) }
                    .frame(height: 42)
                Capsule().fill(own.accent).frame(height: 16)
                HStack(spacing: 6) {
                    Capsule().fill(own.good)
                    Capsule().fill(own.bad)
                }
                .frame(height: 9)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity)
            .frame(height: 146)
            .background(own.background, in: .rect(cornerRadius: 18))
            .overlay { RoundedRectangle(cornerRadius: 18).strokeBorder(isChosen ? theme.accent : theme.edge, lineWidth: isChosen ? 3 : 1) }
            Text(choice.name).font(.subheadline).fontWeight(isChosen ? .semibold : .regular).foregroundStyle(theme.ink)
        }
        .contentShape(.rect)
    }
}
