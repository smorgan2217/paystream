import Foundation
import Palette

enum ThemeChoice: String, CaseIterable, Identifiable {
    case light, dark, classicDark

    var id: Self { self }

    var name: String {
        switch self {
        case .light: "Light"
        case .dark: "Dark"
        case .classicDark: "Classic Dark"
        }
    }

    var palette: Palette {
        switch self {
        case .light: .light
        case .dark: .dark
        case .classicDark: .classicDark
        }
    }
}

/// The theme Seth picked, kept on this device.
@Observable
final class Appearance {
    private enum Key { static let theme = "theme", dark = "lastDarkTheme", matches = "matchesPhone" }

    @ObservationIgnored private let store: UserDefaults
    private(set) var choice: ThemeChoice
    private(set) var lastDark: ThemeChoice
    var matchesPhone: Bool { didSet { store.set(matchesPhone, forKey: Key.matches) } }

    init(store: UserDefaults = .standard) {
        self.store = store
        choice = store.string(forKey: Key.theme).flatMap(ThemeChoice.init) ?? .light
        lastDark = store.string(forKey: Key.dark).flatMap(ThemeChoice.init) ?? .dark
        matchesPhone = store.object(forKey: Key.matches) == nil || store.bool(forKey: Key.matches)
    }

    /// Choosing a theme turns Match iPhone off.
    func choose(_ theme: ThemeChoice) {
        choice = theme
        store.set(theme.rawValue, forKey: Key.theme)
        if theme.palette.isDark {
            lastDark = theme
            store.set(theme.rawValue, forKey: Key.dark)
        }
        matchesPhone = false
    }

    func current(phoneIsDark: Bool) -> ThemeChoice { matchesPhone ? (phoneIsDark ? lastDark : .light) : choice }
    func palette(phoneIsDark: Bool) -> Palette { current(phoneIsDark: phoneIsDark).palette }
}
