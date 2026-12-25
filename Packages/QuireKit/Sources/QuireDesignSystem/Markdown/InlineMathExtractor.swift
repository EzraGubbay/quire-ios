import Foundation

/// Replaces inline math (`$…$`, `\(…\)`, mid-line `$$…$$`) with placeholders the Markdown parser leaves alone.
enum InlineMathExtractor {
    struct Extraction: Equatable {
        /// The prose with each formula replaced by `open + index + close`.
        var markdown: String
        /// The LaTeX sources, in placeholder order.
        var formulas: [String]
    }

    /// Private Use Area scalars; stripped from the input first, so a placeholder is always ours.
    static let open: Unicode.Scalar = "\u{E000}"
    static let close: Unicode.Scalar = "\u{E001}"

    /// `$` follows Pandoc's rule, so currency stays text: it opens only before a non-space and closes only after a
    /// non-space and before a non-digit. Code and escaped `\$` are never math, and math never crosses a blank line.
    static func extract(_ prose: String) -> Extraction {
        var clean = prose
        clean.unicodeScalars.removeAll { $0 == open || $0 == close }
        let codeLines = MarkdownSegmenter.codeLines(of: clean)
        var formulas: [String] = []
        var output: [String] = []
        var chunk: [Substring] = []

        func flush() {
            guard !chunk.isEmpty else { return }
            output.append(scan(chunk.joined(separator: "\n"), into: &formulas))
            chunk.removeAll()
        }

        for (index, line) in MarkdownSegmenter.lines(of: clean).enumerated() {
            if codeLines.contains(index) || line.allSatisfy(\.isWhitespace) {
                flush()
                output.append(String(line))
            } else {
                chunk.append(line)
            }
        }
        flush()
        return Extraction(markdown: output.joined(separator: "\n"), formulas: formulas)
    }

    private static func scan(_ text: String, into formulas: inout [String]) -> String {
        let scalars = Array(text.unicodeScalars)
        var output = String.UnicodeScalarView()
        var index = 0

        func copy(_ end: Int) {
            output.append(contentsOf: scalars[index..<end])
            index = end
        }

        /// Takes `scalars[index..<end]` as a formula with `delimiter` scalars on each side.
        func take(_ end: Int, delimiter: Int) {
            var latex = String.UnicodeScalarView()
            latex.append(contentsOf: scalars[(index + delimiter)..<(end - delimiter)])
            let source = String(latex).trimmingCharacters(in: .whitespacesAndNewlines)
            guard !source.isEmpty else { return copy(end) }
            output.append(open)
            output.append(contentsOf: String(formulas.count).unicodeScalars)
            output.append(close)
            formulas.append(source)
            index = end
        }

        while index < scalars.count {
            let next = index + 1 < scalars.count ? scalars[index + 1] : nil
            switch scalars[index] {
            case "\\":
                if next == "(", let end = closing(["\\", ")"], in: scalars, from: index + 2) {
                    take(end, delimiter: 2)
                } else {
                    copy(min(index + 2, scalars.count))
                }
            case "`":
                copy(codeSpanEnd(in: scalars, at: index))
            case "$" where next == "$":
                if let end = closing(["$", "$"], in: scalars, from: index + 2) {
                    take(end, delimiter: 2)
                } else {
                    copy(index + 2)
                }
            case "$":
                if let end = singleDollarEnd(in: scalars, at: index) {
                    take(end, delimiter: 1)
                } else {
                    copy(index + 1)
                }
            default:
                copy(index + 1)
            }
        }
        return String(output)
    }

    /// The index after the next unescaped `delimiter` (two scalars), or nil.
    private static func closing(_ delimiter: [Unicode.Scalar], in scalars: [Unicode.Scalar], from start: Int) -> Int? {
        var index = start
        while index + 1 < scalars.count {
            if scalars[index] == delimiter[0], scalars[index + 1] == delimiter[1] { return index + 2 }
            index += scalars[index] == "\\" ? 2 : 1
        }
        return nil
    }

    /// The index after the code span opened at `start`; after just the backtick run when it never closes.
    private static func codeSpanEnd(in scalars: [Unicode.Scalar], at start: Int) -> Int {
        func runEnd(_ from: Int) -> Int {
            var index = from
            while index < scalars.count, scalars[index] == "`" { index += 1 }
            return index
        }
        let openerEnd = runEnd(start)
        var index = openerEnd
        while index < scalars.count {
            guard scalars[index] == "`" else {
                index += 1
                continue
            }
            let end = runEnd(index)
            if end - index == openerEnd - start { return end }
            index = end
        }
        return openerEnd
    }

    private static func singleDollarEnd(in scalars: [Unicode.Scalar], at start: Int) -> Int? {
        func isSpace(_ index: Int) -> Bool { scalars[index].properties.isWhitespace }
        guard start + 1 < scalars.count, !isSpace(start + 1) else { return nil }
        var index = start + 1
        while index < scalars.count {
            switch scalars[index] {
            case "\\":
                index += 2
            case "`":
                return nil
            case "$":
                let digitFollows = index + 1 < scalars.count && ("0"..."9").contains(scalars[index + 1])
                return isSpace(index - 1) || digitFollows ? nil : index + 1
            default:
                index += 1
            }
        }
        return nil
    }
}
