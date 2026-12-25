import SwiftUI

extension View {
    /// Applies the Quire look to a view tree: brand tint and the parchment background. Apply once at the root.
    public func quireTheme() -> some View {
        tint(ColorToken.accent.color)
            .background(ColorToken.background.color.ignoresSafeArea())
    }
}

/// A placeholder for a destination whose feature has not landed yet. Natural-aligned and Dynamic Type friendly, so
/// it doubles as the reference for empty states.
public struct PlaceholderScreen: View {
    private let title: LocalizedStringKey
    private let systemImage: String
    private let message: LocalizedStringKey

    public init(_ title: LocalizedStringKey, systemImage: String, message: LocalizedStringKey) {
        self.title = title
        self.systemImage = systemImage
        self.message = message
    }

    public var body: some View {
        ContentUnavailableView {
            Label(title, systemImage: systemImage)
                .font(QuireFont.title)
                .foregroundStyle(ColorToken.textPrimary.color)
        } description: {
            Text(message)
                .font(QuireFont.body)
                .foregroundStyle(ColorToken.textSecondary.color)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(ColorToken.background.color)
    }
}

#Preview("Placeholder · light") {
    PlaceholderScreen("Courses", systemImage: "books.vertical", message: "Nothing here yet.")
}

#Preview("Placeholder · dark, RTL, AX3") {
    PlaceholderScreen("Courses", systemImage: "books.vertical", message: "Nothing here yet.")
        .preferredColorScheme(.dark)
        .environment(\.layoutDirection, .rightToLeft)
        .dynamicTypeSize(.accessibility3)
}
