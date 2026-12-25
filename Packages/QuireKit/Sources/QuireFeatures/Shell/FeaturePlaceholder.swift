import QuireDesignSystem
import SwiftUI

/// The feature folders of this module. Each has a `<Feature>Entry.swift` and a `<Feature>.xcstrings` table.
enum Feature: String, CaseIterable {
    case auth, courses, search, viewer, downloads, notes, chat, uploads, settings, notifications

    /// Accessibility identifier of the feature's not-yet-built content.
    var placeholderIdentifier: String { "placeholder-\(rawValue)" }
}

/// What an Entry shows for a destination whose screen has not landed.
struct FeaturePlaceholder: View {
    let feature: Feature

    init(_ feature: Feature) {
        self.feature = feature
    }

    var body: some View {
        PlaceholderScreen("Coming soon", systemImage: "hammer", message: "This screen is not built yet.")
            .placeholderIdentifier(feature)
    }
}

extension View {
    /// Marks placeholder content as `placeholder-<feature>`, keeping any identifier set around it.
    func placeholderIdentifier(_ feature: Feature) -> some View {
        accessibilityElement(children: .contain)
            .accessibilityIdentifier(feature.placeholderIdentifier)
    }
}
