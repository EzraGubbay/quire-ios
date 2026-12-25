#if canImport(UIKit)
    import SnapshotTesting
    import SwiftUI
    import Testing

    @testable import QuireDesignSystem

    /// Goldens are recorded on the simulator runtime CI pins (see docs/CI-SPEC.md "Pins").
    @Suite("Markdown snapshots")
    @MainActor
    struct MarkdownSnapshotTests {
        private static let note = """
            קונבולוציה של $f$ ושל $g$ מוגדרת לכל $t$, ובקצרה $(f * g)(t)$.

            הסכום $\\sum_{k=1}^{n} k = \\frac{n(n+1)}{2}$ והשורש $\\sqrt{x^2+1}$ נמצאים בתוך השורה.

            $$ (f * g)(t) = \\int_{-\\infty}^{\\infty} f(\\tau)\\, g(t - \\tau)\\, d\\tau $$

            `code` ואז $z$ בסוף.

            English paragraph with inline $e^{i\\pi} + 1 = 0$ stays left to right.
            """

        @Test func hebrewParagraphsWithInlineMathLayOutRightToLeft() {
            let view = MarkdownView(Self.note)
                .padding()
                .frame(width: 390, alignment: .leading)
                .background(Color.white)
                .environment(\.colorScheme, .light)
                .environment(\.dynamicTypeSize, .large)

            assertSnapshot(
                of: view,
                as: .image(
                    precision: 0.99, perceptualPrecision: 0.98, layout: .sizeThatFits,
                    traits: UITraitCollection(displayScale: 2)
                )
            )
        }
    }
#endif
