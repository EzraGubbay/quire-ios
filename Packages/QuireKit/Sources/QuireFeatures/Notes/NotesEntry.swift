import SwiftUI

/// The notes reader's entry point. Replace the body; the parameters are fixed by the frozen shell.
struct NotesEntry: View {
    let courseSlug: String
    let noteId: String

    var body: some View {
        FeaturePlaceholder(.notes)
    }
}
