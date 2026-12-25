import SwiftUI

/// Chat's entry point: the shell builds every Chat destination through it. Replace the body; the parameters are
/// fixed by the frozen shell.
struct ChatEntry: View {
    enum Destination: Hashable {
        /// Root of the Chats tab.
        case recent
        case courseThreads(courseSlug: String, documentId: String?)
        case conversation(courseSlug: String, threadId: String)
        case askAboutDocument(courseSlug: String, fileId: String)
    }

    let destination: Destination

    var body: some View {
        switch destination {
        case .recent:
            ChatsScreen()
        case .courseThreads, .conversation, .askAboutDocument:
            FeaturePlaceholder(.chat)
        }
    }
}
