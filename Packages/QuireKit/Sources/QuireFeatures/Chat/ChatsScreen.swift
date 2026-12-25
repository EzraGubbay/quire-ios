import QuireDesignSystem
import SwiftUI

/// Root of the Chats tab. Placeholder until its epic lands.
struct ChatsScreen: View {
    var body: some View {
        PlaceholderScreen(
            "Chats",
            systemImage: "bubble.left.and.text.bubble.right",
            message: "Your recent conversations with the course AI appear here."
        )
        .placeholderIdentifier(.chat)
        .navigationTitle("Chats")
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen-chats")
    }
}
