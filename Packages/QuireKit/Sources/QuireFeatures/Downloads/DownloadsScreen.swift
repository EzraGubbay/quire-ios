import QuireDesignSystem
import SwiftUI

/// Root of the Downloads tab. Placeholder until its epic lands.
struct DownloadsScreen: View {
    var body: some View {
        PlaceholderScreen(
            "Downloads",
            systemImage: "arrow.down.circle",
            message: "Files you download for offline reading appear here."
        )
        .placeholderIdentifier(.downloads)
        .navigationTitle("Downloads")
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen-downloads")
    }
}
