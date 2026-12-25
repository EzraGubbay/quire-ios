import SwiftUI

#if canImport(UIKit)
    import UIKit
#elseif canImport(AppKit)
    import AppKit
#endif

/// The light or dark variant of a token. Mirrors SwiftUI's `ColorScheme` but is `CaseIterable` for tests.
public enum Appearance: String, Sendable, CaseIterable {
    case light
    case dark

    public init(_ scheme: ColorScheme) {
        self = scheme == .dark ? .dark : .light
    }
}

/// A semantic colour with a light and a dark value. Use `token.color` in views; it follows the system appearance
/// (and any `.preferredColorScheme` override) automatically.
///
/// The palette is the web app's Folio palette, the same one the Android app uses: parchment neutrals with an
/// oxblood accent. Contrast is enforced by `ColorTokenTests`.
public struct ColorToken: Sendable, Hashable {
    public let name: String
    public let light: RGBColor
    public let dark: RGBColor

    public init(_ name: String, light: UInt32, dark: UInt32) {
        self.name = name
        self.light = RGBColor(hex: light)
        self.dark = RGBColor(hex: dark)
    }

    public func resolved(_ appearance: Appearance) -> RGBColor {
        appearance == .dark ? dark : light
    }

    /// A dynamic SwiftUI colour that resolves per trait collection.
    public var color: Color {
        let light = light
        let dark = dark
        #if canImport(UIKit)
            return Color(
                uiColor: UIColor { traits in
                    (traits.userInterfaceStyle == .dark ? dark : light).platformColor
                })
        #elseif canImport(AppKit)
            return Color(
                nsColor: NSColor(name: nil) { appearance in
                    let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
                    return (isDark ? dark : light).platformColor
                })
        #endif
    }
}

extension ColorToken {
    /// Brand accent: tint, primary buttons, selected states.
    public static let accent = ColorToken("accent", light: 0x6E1E2B, dark: 0xE28A93)
    /// Text and icons on an `accent` fill.
    public static let onAccent = ColorToken("onAccent", light: 0xF6F1E7, dark: 0x1C1915)
    /// Tinted container behind accent content (selected rows, badges).
    public static let accentContainer = ColorToken("accentContainer", light: 0xF3E3E4, dark: 0x452028)
    /// Screen background.
    public static let background = ColorToken("background", light: 0xF6F1E7, dark: 0x1C1915)
    /// Cards and grouped rows on the background.
    public static let surface = ColorToken("surface", light: 0xFBF8F1, dark: 0x221E19)
    /// Secondary fills: chips, wells, skeletons.
    public static let surfaceSecondary = ColorToken("surfaceSecondary", light: 0xEAE2D3, dark: 0x2E2923)
    /// Primary text.
    public static let textPrimary = ColorToken("textPrimary", light: 0x1F1B16, dark: 0xEEE7DA)
    /// Secondary text: subtitles, metadata.
    public static let textSecondary = ColorToken("textSecondary", light: 0x4B443B, dark: 0xC9C0B2)
    /// Hairlines between rows.
    public static let separator = ColorToken("separator", light: 0xDDD4C4, dark: 0x3A342B)
    /// Borders that must stay visible (inputs, focus rings): 3:1 against the background.
    public static let separatorStrong = ColorToken("separatorStrong", light: 0x6E665A, dark: 0x948A7C)
    /// Errors and destructive actions.
    public static let danger = ColorToken("danger", light: 0xBA1A1A, dark: 0xFFB4AB)

    /// Every token, for tests and the design-system catalogue.
    public static let all: [ColorToken] = [
        .accent, .onAccent, .accentContainer, .background, .surface, .surfaceSecondary, .textPrimary,
        .textSecondary, .separator, .separatorStrong, .danger,
    ]
}

extension RGBColor {
    #if canImport(UIKit)
        fileprivate var platformColor: UIColor {
            UIColor(red: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1)
        }
    #elseif canImport(AppKit)
        fileprivate var platformColor: NSColor {
            NSColor(srgbRed: CGFloat(red) / 255, green: CGFloat(green) / 255, blue: CGFloat(blue) / 255, alpha: 1)
        }
    #endif
}
