import Foundation
import Markdown

/// One renderable chunk of a note or answer: the same seam as Android's `NoteBlock`.
public enum MarkdownBlock: Equatable, Sendable {
    /// Markdown prose; inline math stays inside it.
    case prose(String)
    /// The source of a `$$ … $$` equation, without the delimiters.
    case math(String)
}

/// Splits raw Markdown into prose and block math (ADR 0001).
///
/// Math has to be cut out **before** CommonMark sees it: the parser would turn `\\` into `\`, `\{` into `{` and pair
/// underscores as emphasis. swift-markdown is used to find the code blocks, where `$$` is literal text.
public enum MarkdownSegmenter {
    /// Block math is taken only when `$$` starts a line and nothing but blanks follows the closing `$$`; anything
    /// else (unclosed, empty, mid-line) stays prose.
    public static func blocks(_ markdown: String) -> [MarkdownBlock] {
        let lines = lines(of: markdown)
        let codeLines = codeLines(of: markdown)
        var blocks: [MarkdownBlock] = []
        var prose: [Substring] = []

        func flush() {
            let text = prose.joined(separator: "\n").trimmingCharacters(in: .newlines)
            if !text.trimmingCharacters(in: .whitespaces).isEmpty { blocks.append(.prose(text)) }
            prose.removeAll()
        }

        var index = 0
        while index < lines.count {
            if !codeLines.contains(index), let math = blockMath(in: lines, at: index) {
                flush()
                blocks.append(.math(math.latex))
                index = math.end + 1
            } else {
                prose.append(lines[index])
                index += 1
            }
        }
        flush()
        return blocks
    }

    static func lines(of markdown: String) -> [Substring] {
        markdown.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline)
    }

    /// Zero-based indices of the lines that belong to a code or HTML block.
    static func codeLines(of markdown: String) -> Set<Int> {
        var collector = CodeLineCollector()
        collector.visit(Document(parsing: markdown))
        return collector.lines
    }

    private static func blockMath(in lines: [Substring], at start: Int) -> (latex: String, end: Int)? {
        let opener = lines[start].drop(while: \.isWhitespace)
        guard opener.hasPrefix("$$") else { return nil }
        var body: [Substring] = []
        var rest = opener.dropFirst(2)
        var index = start
        while true {
            if let close = rest.range(of: "$$") {
                body.append(rest[..<close.lowerBound])
                let latex = body.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
                let isAlone = rest[close.upperBound...].allSatisfy(\.isWhitespace)
                return isAlone && !latex.isEmpty ? (latex, index) : nil
            }
            body.append(rest)
            index += 1
            guard index < lines.count else { return nil }
            rest = lines[index]
            // An unclosed `$$` must not swallow a code fence and pair with a `$$` inside it.
            let trimmed = rest.drop(while: \.isWhitespace)
            if trimmed.hasPrefix("```") || trimmed.hasPrefix("~~~") { return nil }
        }
    }
}

private struct CodeLineCollector: MarkupWalker {
    var lines: Set<Int> = []

    mutating func visitCodeBlock(_ codeBlock: CodeBlock) { add(codeBlock.range) }

    mutating func visitHTMLBlock(_ html: HTMLBlock) { add(html.range) }

    private mutating func add(_ range: SourceRange?) {
        guard let range else { return }
        // Source lines are one-based.
        lines.formUnion((range.lowerBound.line - 1)...(range.upperBound.line - 1))
    }
}
