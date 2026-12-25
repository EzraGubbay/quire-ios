import Testing

@testable import QuireCore

/// Twin of Android's `CitationParserTest`.
struct CitationParserTests {
    private func cite(_ n: Int, kind: Citation.Kind = .document, pageNo: Int? = 7) -> Citation {
        Citation(n: n, kind: kind, id: "id-\(n)", title: "Title \(n)", pageNo: pageNo)
    }

    /// Android asserts UTF-16 `IntRange`s; the same offsets, as half-open ranges.
    private func ranges(_ text: String) -> [Found] {
        CitationParser.markerMatches(in: text).map { match in
            let utf16 = text.utf16
            let lower = utf16.distance(from: utf16.startIndex, to: match.range.lowerBound)
            let upper = utf16.distance(from: utf16.startIndex, to: match.range.upperBound)
            return Found(n: match.n, range: lower..<upper)
        }
    }

    private struct Found: Equatable {
        let n: Int
        let range: Range<Int>
    }

    @Test(arguments: [
        ("a [2] b [1] c [2]", [2, 1]),
        ("see [1][2].", [1, 2]),
        ("x\n```\nval a = b[1]\n```\ny [3]", [3]),
        ("x\r\n```\r\nb[1]\r\n```\r\ny [3]", [3]),
        ("unclosed ```\nb[1] [2]", []),
        ("`a[1]` then [2]", [2]),
        ("a lone ` backtick\n[1] and ` another", [1]),
        ("[a] [] [x1]", []),
    ])
    func markers(text: String, expected: [Int]) {
        #expect(CitationParser.markers(in: text) == expected)
    }

    @Test func chipsDropMarkerWithoutMatchingCitation() {
        #expect(CitationParser.chips(in: "one [1] two [9]", citations: [cite(1)]) == [cite(1)])
    }

    @Test func chipsFollowMarkerOrder() {
        #expect(CitationParser.chips(in: "[2] [1]", citations: [cite(1), cite(2)]) == [cite(2), cite(1)])
    }

    @Test func sourcesSortedByNumber() {
        #expect(CitationParser.sources([cite(2), cite(1)]).map(\.n) == [1, 2])
    }

    @Test func documentCitationMapsToViewerTargetAtPage() {
        #expect(cite(1).viewerTarget(course: "c") == CitationViewerTarget(course: "c", fileId: "id-1", page: 7))
    }

    @Test func documentCitationWithoutPageOpensAtDefault() {
        #expect(
            cite(1, pageNo: nil).viewerTarget(course: "c")
                == CitationViewerTarget(course: "c", fileId: "id-1", page: nil))
    }

    @Test(arguments: ["note", "mystery", ""])
    func nonDocumentCitationIsNotOpenable(kind: String) {
        let citation = cite(1, kind: Citation.Kind(rawValue: kind))
        #expect(!citation.isOpenable)
        #expect(citation.viewerTarget(course: "c") == nil)
    }

    @Test func documentCitationIsOpenable() {
        #expect(cite(1).isOpenable)
    }

    @Test func sourceLabelIncludesPageWhenKnown() {
        #expect(cite(1).sourceLabel(pageLabel: "p.") == "Title 1, p. 7")
        #expect(cite(1, pageNo: nil).sourceLabel(pageLabel: "p.") == "Title 1")
    }

    @Test func everyOccurrenceWithRanges() {
        #expect(ranges("a [1] b [1]") == [Found(n: 1, range: 2..<5), Found(n: 1, range: 8..<11)])
    }

    @Test func adjacentMarkers() {
        #expect(ranges("[1][2]") == [Found(n: 1, range: 0..<3), Found(n: 2, range: 3..<6)])
    }

    @Test(arguments: ["slides [1", "slides [", "[12", "[1 ]", "x [", "x [1"])
    func streamingPartialsDoNotMatchUntilClosed(text: String) {
        #expect(ranges(text).isEmpty)
    }

    @Test(arguments: ["[1000]", "[a]", "[]", "[x1]", "[1a]", "[1, 2]", "[^1]", "[١]"])
    func notAMarker(text: String) {
        #expect(ranges(text).isEmpty)
    }

    @Test func edgeCases() {
        #expect(ranges("[0]").map(\.n) == [0])
        #expect(ranges("[999]").map(\.n) == [999])
        #expect(ranges("[[1]]") == [Found(n: 1, range: 1..<4)])
        #expect(ranges("x [1]") == [Found(n: 1, range: 2..<5)])
    }

    /// A slice keeps its base string's indices: the ranges must index the slice, not a copy of it.
    @Test func rangesIndexASliceItself() {
        let slice = "שלום [1] then [2]".dropFirst(9)
        #expect(CitationParser.markerMatches(in: slice).map { String(slice[$0.range]) } == ["[2]"])
    }

    @Test func rangesAreCorrectAfterHebrewAndEmoji() {
        #expect(ranges("שלום 👍 [1]") == [Found(n: 1, range: 8..<11)])
    }
}
