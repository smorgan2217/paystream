import Testing
@testable import Palette

@Suite struct ContrastTests {
    static let themes: [(String, Palette)] = [("Light", .light), ("Dark", .dark), ("Classic Dark", .classicDark)]

    @Test func knownPairs() {
        #expect(abs(Palette.contrast(0x000000, 0xFFFFFF) - 21) < 0.001)
        #expect(abs(Palette.contrast(0x767676, 0xFFFFFF) - 4.54) < 0.01)
    }

    @Test(arguments: themes) func wordsCanBeRead(name: String, p: Palette) {
        for surface in [p.background, p.card, p.note] {
            for words in [p.ink, p.secondary, p.accent, p.good, p.attention, p.bad] {
                #expect(Palette.contrast(words, surface) >= 4.5, "\(name) \(String(words, radix: 16)) on \(String(surface, radix: 16))")
            }
        }
        #expect(Palette.contrast(p.ink, p.field) >= 4.5)
        #expect(Palette.contrast(p.secondary, p.field) >= 4.5)
        #expect(Palette.contrast(p.onAccent, p.accent) >= 4.5)
        #expect(Palette.contrast(p.onTint, p.tint) >= 4.5)
        #expect(Palette.contrast(p.onGood, p.good) >= 4.5)
    }

    @Test(arguments: themes) func edgesOfControlsCanBeSeen(name: String, p: Palette) {
        #expect(Palette.contrast(p.edge, p.card) >= 3, "\(name)")
        #expect(Palette.contrast(p.edge, p.field) >= 3, "\(name)")
    }
}
