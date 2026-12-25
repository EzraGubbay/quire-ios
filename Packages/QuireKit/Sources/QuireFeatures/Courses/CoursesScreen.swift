import QuireDesignSystem
import SwiftUI

/// Root of the Courses tab. Placeholder until its epic lands.
struct CoursesScreen: View {
    var body: some View {
        PlaceholderScreen(
            "Courses",
            systemImage: "books.vertical",
            message: "Pair this iPhone with your Quire server to see your courses here."
        )
        .placeholderIdentifier(.courses)
        .navigationTitle("Courses")
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("screen-courses")
    }
}
