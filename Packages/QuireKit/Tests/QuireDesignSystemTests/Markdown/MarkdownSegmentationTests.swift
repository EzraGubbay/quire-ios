import Testing

@testable import QuireDesignSystem

@Suite("Markdown segmentation")
struct MarkdownSegmentationTests {
    private func blocks(_ markdown: String) -> [MarkdownBlock] {
        MarkdownSegmenter.blocks(markdown)
    }

    @Test func blankInputHasNoBlocks() {
        #expect(blocks("").isEmpty)
        #expect(blocks("\n\n  \n").isEmpty)
    }

    @Test func plainProseIsOneBlock() {
        #expect(blocks("# Title\n\nHello\n") == [.prose("# Title\n\nHello")])
    }

    @Test func singleLineBlockMathSplitsProse() {
        #expect(blocks("Before\n\n$$ x^2 $$\n\nAfter") == [.prose("Before"), .math("x^2"), .prose("After")])
    }

    @Test func multiLineBlockMathIsCollected() {
        #expect(blocks("$$\n\\int_0^1 f\n= 1\n$$\ntail") == [.math("\\int_0^1 f\n= 1"), .prose("tail")])
    }

    @Test func texSourceSurvivesUnchanged() {
        // CommonMark would eat `\\`, `\{` and pair the underscores; math must be cut out before that.
        #expect(blocks("$$\na_1 \\\\ \\{b_2\\}\n$$") == [.math("a_1 \\\\ \\{b_2\\}")])
    }

    @Test(arguments: ["```\n$$ x $$\n```", "~~~tex\n$$\nx\n$$\n~~~", "Code:\n\n    $$ x $$"])
    func blockMathInsideCodeIsNotMath(markdown: String) {
        #expect(blocks(markdown) == [.prose(markdown)])
    }

    @Test(arguments: ["a\n$$\nx", "$$\nx\n\n```\n$$\n```", "$$", "$$$$"])
    func unclosedOrEmptyBlockMathStaysProse(markdown: String) {
        #expect(blocks(markdown) == [.prose(markdown)])
    }

    @Test func textAfterTheClosingDelimiterKeepsTheLineAsProse() {
        #expect(blocks("$$x$$ is inline here") == [.prose("$$x$$ is inline here")])
    }

    @Test func escapedDollarsDoNotOpenBlockMath() {
        #expect(blocks("\\$$ not math $$") == [.prose("\\$$ not math $$")])
    }
}

@Suite("Inline math extraction")
struct InlineMathTests {
    private func formulas(_ markdown: String) -> [String] {
        InlineMathExtractor.extract(markdown).formulas
    }

    @Test func dollarsAndParensAreExtracted() {
        #expect(formulas("Euler $e^{i\\pi}$ and \\( x_1 \\) and $$y$$") == ["e^{i\\pi}", "x_1", "y"])
    }

    @Test func extractedMathLeavesAPlaceholder() {
        let extraction = InlineMathExtractor.extract("a $x$ b")
        #expect(!extraction.markdown.contains("$"))
        #expect(extraction.markdown.hasPrefix("a ") && extraction.markdown.hasSuffix(" b"))
    }

    @Test(arguments: [
        "Use `$x$` here",
        "``a ` $x$``",
        "```\n$x$\n```",
        "open `$a` close$",
        "literal \\$x\\$ here",
        "It costs $5 and $10 in total.",
        "from $3 to 4$5",
        "price $x\n\nnew paragraph$",
        "so the value $x^",
        "mid-stream $$x + 1",
        "a \\\\(b\\) c",
    ])
    func isLeftUntouched(markdown: String) {
        let extraction = InlineMathExtractor.extract(markdown)
        #expect(extraction.formulas.isEmpty)
        #expect(extraction.markdown == markdown)
    }

    @Test func escapedDollarInsideMathDoesNotCloseIt() {
        #expect(formulas("$\\$5 + x$") == ["\\$5 + x"])
    }

    @Test func mathAfterACodeSpanIsStillFound() {
        #expect(formulas("`$HOME` then $y$") == ["y"])
    }

    @Test func hebrewAdjacentToDollarsIsMath() {
        #expect(formulas("השונות$\\sigma^2$היא") == ["\\sigma^2"])
    }
}

@Suite("Paragraphs and base direction")
struct MarkdownParagraphTests {
    @Test func runsKeepStylesAndMath() {
        let paragraphs = MarkdownParagraph.parse("Let **$f$** be *smooth* in `C^1`.")
        #expect(
            paragraphs.map(\.runs) == [
                [
                    .text("Let ", []), .math("f"), .text(" be ", []), .text("smooth", .emphasis),
                    .text(" in ", []), .text("C^1", .code), .text(".", []),
                ]
            ])
    }

    @Test func headingsKeepTheirLevel() {
        #expect(MarkdownParagraph.parse("## Title\n\nbody").map(\.headingLevel) == [2, nil])
    }

    @Test(arguments: [
        ("קונבולוציה היא פעולה", BaseDirection.rightToLeft),
        ("$f$ היא פונקציה", .rightToLeft),
        ("`code` ואז טקסט", .rightToLeft),
        ("Convolution היא פעולה", .leftToRight),
        ("plain English", .leftToRight),
    ])
    func directionComesFromTheFirstStrongCharacter(markdown: String, expected: BaseDirection) {
        #expect(MarkdownParagraph.parse(markdown).first?.direction == expected)
    }

    @Test func aParagraphWithNoStrongCharacterInherits() {
        #expect(MarkdownParagraph.parse("$x$ = 1").first?.direction == nil)
    }
}
