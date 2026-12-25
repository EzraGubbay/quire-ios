import SwiftUI

/// Courses' entry point: the shell builds every Courses destination through it. Replace the body; the parameters are
/// fixed by the frozen shell.
struct CoursesEntry: View {
    enum Destination: Hashable {
        /// Root of the Courses tab.
        case list
        case course(slug: String)
    }

    let destination: Destination

    var body: some View {
        switch destination {
        case .list:
            CoursesScreen()
        case .course:
            FeaturePlaceholder(.courses)
        }
    }
}
