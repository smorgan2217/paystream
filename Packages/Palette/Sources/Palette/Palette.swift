/// One theme's colors as 0xRRGGBB, from the approved design. No color is written anywhere else.
public struct Palette: Hashable, Sendable {
    public let isDark: Bool
    public let background, card, note, field: UInt32
    public let ink, secondary, line, edge: UInt32
    /// Things to press, and what is written on them.
    public let accent, onAccent, tint, onTint: UInt32
    /// Money in, needs you, and under the floor.
    public let good, onGood, attention, bad: UInt32

    public static let light = Palette(
        isDark: false, background: 0xF1F1F5, card: 0xFFFFFF, note: 0xF1F1F5, field: 0xFFFFFF,
        ink: 0x17171A, secondary: 0x5E5E65, line: 0xE3E3E8, edge: 0x8A8A92,
        accent: 0x0A5FC4, onAccent: 0xFFFFFF, tint: 0xE8F0FB, onTint: 0x0A5FC4,
        good: 0x1A7A36, onGood: 0xFFFFFF, attention: 0x8A5200, bad: 0xC22A1E
    )

    /// Blue-black.
    public static let dark = Palette(
        isDark: true, background: 0x0E141B, card: 0x18212B, note: 0x111920, field: 0x0E141B,
        ink: 0xEEF3F7, secondary: 0xA0ADBA, line: 0x2A3642, edge: 0x6F7F8D,
        accent: 0x8CCBFF, onAccent: 0x0E141B, tint: 0x24323F, onTint: 0x8CCBFF,
        good: 0x62D394, onGood: 0x0E141B, attention: 0xFFBE5C, bad: 0xFF8A7E
    )

    /// True black.
    public static let classicDark = Palette(
        isDark: true, background: 0x000000, card: 0x1C1C1E, note: 0x2C2C2E, field: 0x000000,
        ink: 0xFFFFFF, secondary: 0xA8A8AF, line: 0x38383A, edge: 0x7C7C82,
        accent: 0x6CB4FF, onAccent: 0x000000, tint: 0x2C2C2E, onTint: 0x6CB4FF,
        good: 0x30D158, onGood: 0x000000, attention: 0xFFB340, bad: 0xFF7A70
    )

    public static func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        func brightness(_ color: UInt32) -> Double {
            func part(_ shift: UInt32) -> Double {
                let value = Double((color >> shift) & 0xFF) / 255
                if value <= 0.04045 { return value / 12.92 }
                // ((value + 0.055) / 1.055) ^ 2.4, without needing a math library.
                let base = (value + 0.055) / 1.055
                var fifth = base
                for _ in 0..<40 { fifth -= (fifth * fifth * fifth * fifth * fifth - base) / (5 * fifth * fifth * fifth * fifth) }
                return base * base * fifth * fifth
            }
            return 0.2126 * part(16) + 0.7152 * part(8) + 0.0722 * part(0)
        }
        let (x, y) = (brightness(a), brightness(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }
}
