import SwiftUI

/// The document viewer's entry point. Replace the body; the parameters are fixed by the frozen shell.
struct ViewerEntry: View {
    let courseSlug: String
    let fileId: String
    /// Page to open at, or `nil` to resume where the user left off.
    let page: Int?

    var body: some View {
        FeaturePlaceholder(.viewer)
    }
}
