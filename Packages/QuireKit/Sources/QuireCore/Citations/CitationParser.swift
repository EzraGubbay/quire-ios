/// One `[n]` occurrence: its number and the range of the whole `[n]` in the parsed text.
public struct MarkerMatch: Sendable, Equatable {
    public let n: Int
    public let range: Range<String.Index>
}

/// Pure `[n]` marker parsing and citation mapping for assistant answers. Mirrors Android's `CitationParser`.
public enum CitationParser {
    /// Every `[n]` in `text` in order, repeats included. Code is not excluded here: the renderer skips the markers
    /// whose range overlaps code, math or a link. Ranges index `text` itself, also when it is a slice.
    public static func markerMatches<Text: StringProtocol>(in text: Text) -> [MarkerMatch]
    where Text.SubSequence == Substring {
        let marker = /\[([0-9]{1,3})\]/.matchingSemantics(.unicodeScalar)
        return text.matches(of: marker).compactMap { match in
            Int(match.output.1).map { MarkerMatch(n: $0, range: match.range) }
        }
    }

    /// Distinct markers in order of first appearance, ignoring any inside code (fenced or inline).
    public static func markers(in text: String) -> [Int] {
        // An unclosed fence runs to the end: while an answer streams, its code is still code.
        let fenced = /```.*?(?:```|\z)/.dotMatchesNewlines().matchingSemantics(.unicodeScalar)
        let inline = /`[^`\n]*`/.matchingSemantics(.unicodeScalar)
        let prose = text.replacing(fenced, with: " ").replacing(inline, with: " ")
        var seen: Set<Int> = []
        return markerMatches(in: prose).map(\.n).filter { seen.insert($0).inserted }
    }

    /// The citations referenced by a marker in `text`, in marker order; a marker with no citation is dropped.
    public static func chips(in text: String, citations: [Citation]) -> [Citation] {
        let byNumber = Dictionary(citations.map { ($0.n, $0) }, uniquingKeysWith: { _, last in last })
        return markers(in: text).compactMap { byNumber[$0] }
    }

    /// Every cited item, ordered by its number, for the Sources row.
    public static func sources(_ citations: [Citation]) -> [Citation] {
        citations.sorted { $0.n < $1.n }
    }
}
