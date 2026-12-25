import SwiftUI

/// Prototype renderer of ADR 0001: prose as SwiftUI `Text` with inline math images on the baseline, block math as its
/// own scrollable view, and one base direction per paragraph. iE5-S6a grows it into the notes renderer.
public struct MarkdownView: View {
    private let blocks: [MarkdownBlock]
    private let mathIdentifier: String

    /// - Parameter mathIdentifier: the accessibility identifier of block equations (`note-math` or `answer-math`).
    public init(_ markdown: String, mathIdentifier: String = "note-math") {
        blocks = MarkdownSegmenter.blocks(markdown)
        self.mathIdentifier = mathIdentifier
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                switch block {
                case .prose(let prose):
                    ForEach(Array(MarkdownParagraph.parse(prose).enumerated()), id: \.offset) { _, paragraph in
                        ParagraphView(paragraph: paragraph)
                    }
                case .math(let latex):
                    BlockMathView(latex: latex)
                        .accessibilityIdentifier(mathIdentifier)
                }
            }
        }
    }
}

private struct ParagraphView: View {
    let paragraph: MarkdownParagraph

    @Environment(\.layoutDirection) private var inheritedDirection
    @ScaledMetric(relativeTo: .body) private var bodySize: CGFloat = 17

    var body: some View {
        text
            .font(font)
            // Wrap to as many lines as needed; never truncate a paragraph.
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(ColorToken.textPrimary.color)
            .frame(maxWidth: .infinity, alignment: .leading)
            // The environment decides which edge `leading` is; the mark in `text` decides the bidi base direction.
            .environment(\.layoutDirection, direction)
            .accessibilityLabel(Text(verbatim: spoken))
    }

    private var direction: LayoutDirection {
        switch paragraph.direction {
        case .leftToRight: .leftToRight
        case .rightToLeft: .rightToLeft
        case nil: inheritedDirection
        }
    }

    private var font: Font {
        switch paragraph.headingLevel {
        case 1: .system(.title, design: .serif, weight: .semibold)
        case 2: QuireFont.title
        case .some: QuireFont.headline
        case nil: QuireFont.reading
        }
    }

    /// Point size formulas are typeset at, matching `font` at the reader's Dynamic Type size.
    private var mathSize: CGFloat {
        switch paragraph.headingLevel {
        case 1: bodySize * 28 / 17
        case 2: bodySize * 22 / 17
        default: bodySize
        }
    }

    /// One `Text` for the whole paragraph, so the system's bidirectional algorithm orders Hebrew, Latin and formulas
    /// and breaks the lines. Each formula is a single neutral character to it and keeps its own left-to-right layout.
    private var text: Text {
        var joined = LocalizedStringKey.StringInterpolation(
            literalCapacity: 0, interpolationCount: paragraph.runs.count + 1
        )
        // `Text` orders a paragraph by its first strong character, code included. A leading direction mark keeps the
        // ordering in step with `direction`, which skips code and math.
        switch paragraph.direction {
        case .leftToRight: joined.appendInterpolation(Text(verbatim: "\u{200E}"))
        case .rightToLeft: joined.appendInterpolation(Text(verbatim: "\u{200F}"))
        case nil: break
        }
        for run in paragraph.runs {
            joined.appendInterpolation(piece(run))
        }
        return Text(LocalizedStringKey(stringInterpolation: joined))
    }

    private func piece(_ run: InlineRun) -> Text {
        switch run {
        case .text(let string, let style):
            var attributed = AttributedString(string)
            var intent: InlinePresentationIntent = []
            if style.contains(.emphasis) { intent.insert(.emphasized) }
            if style.contains(.strong) { intent.insert(.stronglyEmphasized) }
            if style.contains(.code) { intent.insert(.code) }
            attributed.inlinePresentationIntent = intent
            return Text(attributed)
        case .math(let latex):
            guard let math = MathRenderer.render(latex, fontSize: mathSize, display: false) else {
                return Text(verbatim: "$\(latex)$").monospaced()
            }
            return Text(math.image).baselineOffset(-math.depth)
        }
    }

    /// VoiceOver reads formulas as their LaTeX source.
    private var spoken: String {
        paragraph.runs.map { run in
            switch run {
            case .text(let string, _): string
            case .math(let latex): latex
            }
        }
        .joined()
    }
}

private struct BlockMathView: View {
    let latex: String

    @ScaledMetric(relativeTo: .body) private var size: CGFloat = 19

    var body: some View {
        Group {
            if let math = MathRenderer.render(latex, fontSize: size, display: true) {
                ViewThatFits(in: .horizontal) {
                    math.image
                    ScrollView(.horizontal) { math.image }
                }
                .foregroundStyle(ColorToken.textPrimary.color)
            } else {
                Text(verbatim: latex).monospaced()
            }
        }
        .frame(maxWidth: .infinity)
        // Formulas read left to right, including where a scrolled wide one starts.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: latex))
    }
}
