import QuireDesignSystem
import Testing

@Suite("Colour tokens")
struct ColorTokenTests {
    @Test("hex parsing")
    func hex() {
        let color = RGBColor(hex: 0x6E1E2B)
        #expect(color.red == 0x6E)
        #expect(color.green == 0x1E)
        #expect(color.blue == 0x2B)
    }

    @Test("WCAG luminance and contrast match the reference values")
    func contrastReference() {
        #expect(RGBColor.white.relativeLuminance == 1)
        #expect(RGBColor.black.relativeLuminance == 0)
        #expect(RGBColor.contrastRatio(.black, .white) == 21)
        #expect(RGBColor.contrastRatio(.white, .black) == 21)
        // #777777 on white is the classic 4.48:1 just below AA.
        let grey = RGBColor.contrastRatio(RGBColor(hex: 0x777777), .white)
        #expect(grey > 4.47 && grey < 4.49)
    }

    /// Text and the backgrounds it sits on, in both appearances: WCAG AA for body text (4.5:1).
    @Test("text tokens reach AA on every background", arguments: Appearance.allCases)
    func textContrast(appearance: Appearance) {
        let backgrounds: [ColorToken] = [.background, .surface, .surfaceSecondary]
        let texts: [ColorToken] = [.textPrimary, .textSecondary, .accent, .danger]
        for background in backgrounds {
            for text in texts {
                let ratio = RGBColor.contrastRatio(text.resolved(appearance), background.resolved(appearance))
                #expect(ratio >= 4.5, "\(text.name) on \(background.name) in \(appearance) is \(ratio):1")
            }
        }
    }

    @Test("text on the accent fill reaches AA", arguments: Appearance.allCases)
    func onAccentContrast(appearance: Appearance) {
        let ratio = RGBColor.contrastRatio(
            ColorToken.onAccent.resolved(appearance), ColorToken.accent.resolved(appearance))
        #expect(ratio >= 4.5)
    }

    @Test("separators stay visible (3:1 non-text contrast) against the background", arguments: Appearance.allCases)
    func separatorContrast(appearance: Appearance) {
        let ratio = RGBColor.contrastRatio(
            ColorToken.separatorStrong.resolved(appearance), ColorToken.background.resolved(appearance))
        #expect(ratio >= 3)
    }

    @Test("every token has a distinct name and differs between light and dark")
    func tokensAreComplete() {
        let names = ColorToken.all.map(\.name)
        #expect(Set(names).count == names.count)
        for token in ColorToken.all {
            #expect(token.light != token.dark, "\(token.name) has no dark variant")
        }
    }
}
