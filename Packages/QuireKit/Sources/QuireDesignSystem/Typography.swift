import SwiftUI

/// Type ramp. Every style is built on a system text style, so it scales with Dynamic Type up to the largest
/// accessibility size. Reading text uses Literata (the web and Android reading face), titles the system serif design
/// (the web app's book feel); chrome stays in the default design.
public enum QuireFont {
    public static let largeTitle = Font.system(.largeTitle, design: .serif, weight: .semibold)
    public static let title = Font.system(.title2, design: .serif, weight: .semibold)
    public static let headline = Font.system(.headline)
    public static let body = Font.system(.body)
    /// Long-form reading: notes and AI answers.
    public static let reading = ReadingFont.body(isAvailable: ReadingFont.isAvailable)
    public static let callout = Font.system(.callout)
    public static let footnote = Font.system(.footnote)
    public static let caption = Font.system(.caption)
    public static let code = Font.system(.callout, design: .monospaced)
}

/// Spacing scale in points. Use with `@ScaledMetric` where a gap should grow with Dynamic Type.
public enum QuireSpacing {
    public static let xxSmall: CGFloat = 2
    public static let xSmall: CGFloat = 4
    public static let small: CGFloat = 8
    public static let medium: CGFloat = 12
    public static let large: CGFloat = 16
    public static let xLarge: CGFloat = 24
    public static let xxLarge: CGFloat = 32
}

/// Corner radii. Use with `RoundedRectangle(cornerRadius:style: .continuous)`.
public enum QuireRadius {
    public static let small: CGFloat = 8
    public static let medium: CGFloat = 12
    public static let large: CGFloat = 20
}
