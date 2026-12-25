import Foundation
import Markdown

/// The base writing direction of one paragraph.
public enum BaseDirection: Equatable, Sendable {
    case leftToRight
    case rightToLeft
}

struct InlineStyle: OptionSet, Sendable {
    let rawValue: Int

    static let emphasis = InlineStyle(rawValue: 1)
    static let strong = InlineStyle(rawValue: 2)
    static let code = InlineStyle(rawValue: 4)
}

enum InlineRun: Equatable, Sendable {
    case text(String, InlineStyle)
    case math(String)
}

/// A paragraph or heading of a prose block, flattened to styled text and math runs.
///
/// Spike scope: list markers, quote bars, tables and links are flattened to their text; iE5-S6a adds them.
struct MarkdownParagraph: Equatable, Sendable {
    var runs: [InlineRun]
    var headingLevel: Int?

    static func parse(_ prose: String) -> [MarkdownParagraph] {
        let extraction = InlineMathExtractor.extract(prose)
        var builder = ParagraphBuilder(formulas: extraction.formulas)
        builder.visit(Document(parsing: extraction.markdown))
        return builder.paragraphs
    }

    /// From the first strong character of the prose, ignoring math and code (Unicode rules P2 and P3); nil when there
    /// is none, so the paragraph inherits the surrounding direction.
    var direction: BaseDirection? {
        for case .text(let text, let style) in runs where !style.contains(.code) {
            for scalar in text.unicodeScalars where scalar.properties.isAlphabetic {
                return Self.isRightToLeft(scalar) ? .rightToLeft : .leftToRight
            }
        }
        return nil
    }

    /// Hebrew, Arabic and their presentation forms.
    private static func isRightToLeft(_ scalar: Unicode.Scalar) -> Bool {
        switch scalar.value {
        case 0x0590...0x08FF, 0xFB1D...0xFDFF, 0xFE70...0xFEFF: true
        default: false
        }
    }
}

private struct ParagraphBuilder: MarkupWalker {
    let formulas: [String]
    var paragraphs: [MarkdownParagraph] = []
    private var runs: [InlineRun] = []
    private var style: InlineStyle = []

    init(formulas: [String]) {
        self.formulas = formulas
    }

    mutating func visitParagraph(_ paragraph: Paragraph) { collect(paragraph, headingLevel: nil) }

    mutating func visitHeading(_ heading: Heading) { collect(heading, headingLevel: heading.level) }

    mutating func visitTableCell(_ cell: Markdown.Table.Cell) { collect(cell, headingLevel: nil) }

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) {
        let code = codeBlock.code.trimmingCharacters(in: .newlines)
        paragraphs.append(MarkdownParagraph(runs: [.text(code, .code)]))
    }

    mutating func visitText(_ text: Markdown.Text) {
        var literal = String.UnicodeScalarView()
        var digits: String?
        for scalar in text.string.unicodeScalars {
            switch scalar {
            case InlineMathExtractor.open:
                append(String(literal))
                literal = .init()
                digits = ""
            case InlineMathExtractor.close:
                if let index = digits.flatMap(Int.init), formulas.indices.contains(index) {
                    runs.append(.math(formulas[index]))
                }
                digits = nil
            default:
                if digits == nil { literal.append(scalar) } else { digits?.unicodeScalars.append(scalar) }
            }
        }
        append(String(literal))
    }

    mutating func visitEmphasis(_ emphasis: Emphasis) { styled(.emphasis, emphasis) }

    mutating func visitStrong(_ strong: Strong) { styled(.strong, strong) }

    mutating func visitInlineCode(_ inlineCode: InlineCode) { append(inlineCode.code, adding: .code) }

    mutating func visitSoftBreak(_ softBreak: SoftBreak) { append(" ") }

    mutating func visitLineBreak(_ lineBreak: LineBreak) { append("\n") }

    mutating func visitInlineHTML(_ inlineHTML: InlineHTML) { append(inlineHTML.rawHTML) }

    private mutating func styled(_ added: InlineStyle, _ markup: some Markup) {
        let previous = style
        style.insert(added)
        descendInto(markup)
        style = previous
    }

    private mutating func collect(_ markup: some Markup, headingLevel: Int?) {
        runs = []
        descendInto(markup)
        if !runs.isEmpty { paragraphs.append(MarkdownParagraph(runs: runs, headingLevel: headingLevel)) }
    }

    /// Appends text, merging it into the previous run when the style matches.
    private mutating func append(_ text: String, adding: InlineStyle = []) {
        guard !text.isEmpty else { return }
        let style = style.union(adding)
        if case .text(let previous, style) = runs.last {
            runs[runs.count - 1] = .text(previous + text, style)
        } else {
            runs.append(.text(text, style))
        }
    }
}
