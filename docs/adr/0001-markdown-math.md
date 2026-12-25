# ADR 0001: Markdown and LaTeX rendering for notes and chat answers

Status: accepted (spike iE5-SP). Android counterpart: quire-android `docs/adr/0002-markdown-latex-rendering.md`.

## Context

Course notes and AI answers are math-heavy and routinely mix Hebrew (right to left) with inline and block LaTeX in the
same paragraph. The app gets raw Markdown from the mobile API, renders it read-only and offline, follows light, dark and
Dynamic Type, and may not use a web view (native only). Block equations need their own accessibility element
(`note-math`, `answer-math`) with the LaTeX source as label. The open risk was inline math inside a right-to-left
paragraph in SwiftUI `Text` (baseline and direction).

## Decision

**Parse with swift-markdown, typeset with SwiftMath, and draw each prose paragraph as one SwiftUI `Text` with inline
formulas as images on the baseline. The flow-layout fallback is not needed.**

The prototype is in `QuireDesignSystem/Markdown/`:

1. **Segmentation** (`MarkdownSegmenter`): the raw Markdown is split into prose and block-math blocks (`$$ … $$`
   starting a line). swift-markdown supplies the code-block line ranges, where `$$` is literal. Unclosed or empty
   delimiters stay prose.
2. **Inline math is cut out before parsing** (`InlineMathExtractor`): `$…$`, `\(…\)` and mid-line `$$…$$` become
   private-use placeholders. CommonMark would otherwise turn `\\` into `\`, `\{` into `{` and read `_` as emphasis.
   Code spans, code blocks and `\$` are never math; `$` follows Pandoc's rule, so currency stays text.
3. **Paragraph model** (`MarkdownParagraph`): the swift-markdown tree is flattened into styled text and math runs.
4. **Typesetting** (`MathRenderer`): SwiftMath's `MathImage` returns an image plus ascent and descent. The image is
   placed with `.baselineOffset(-depth)`, rendered as a template (it takes the text colour in light and dark), sized
   from a `@ScaledMetric` and cached by source, size and style. A formula SwiftMath cannot parse shows its source.
5. **Direction**: each paragraph takes its base direction from its first strong character outside math and code. The
   view sets `layoutDirection` for that paragraph (which edge is `leading`) and prefixes `Text` with U+200F or U+200E
   (the order of the runs).

## Evidence

Golden: `QuireDesignSystemTests/Markdown/__Snapshots__/` (iPhone 16 simulator, iOS 26.5, the CI pin). The same view rendered on iOS 18.3 (the deployment floor) by a one-off local run shows the same layout.

- Hebrew paragraphs with inline math are right-aligned, read right to left and wrap correctly; the formulas keep their
  own left-to-right layout, including `(f * g)(t)` next to Hebrew punctuation.
- Baselines line up for letters, a radical, a sum with limits and a fraction; tall formulas make their line taller.
- An English paragraph in the same note stays left to right.
- The environment alone is not enough: `Text` orders a paragraph by its first strong character, so a Hebrew paragraph
  that opens with a code span was right-aligned but ordered left to right. The direction mark fixes it; the golden
  covers that case.

## Alternatives

- **Custom flow `Layout` of word and formula views** (the planned fallback). Rejected: it would have to reimplement the
  Unicode bidirectional algorithm and line breaking, and loses paragraph-level VoiceOver.
- **TextKit 2 (`UITextView` with `NSTextAttachment`)**. Works for direction and baselines and gives text selection, but
  needs a representable, manual self-sizing and its own link handling. Keep it as the next step if selection or
  wide-formula handling becomes a requirement.
- **Web view with KaTeX**. Rejected by the native-only rule.

## Parity with Android (ADR 0002)

| Topic | Android | iOS |
|---|---|---|
| Prose engine | Markwon `TextView`, platform bidi | swift-markdown + SwiftUI `Text`, platform bidi |
| Math engine | JLaTeXMath | SwiftMath |
| Seam | `NoteBlock.Text` / `Math` | `MarkdownBlock.prose` / `math` |
| Inline `$…$` | rewritten to Markwon's `$$…$$` | cut out before parsing |
| Closing `$$` | first line ending in `$$` | first `$$`; text after it keeps the line inline |
| `$` rule | Pandoc for chat, remark-math for notes | Pandoc only, so far |
| Block math tag | `note-math` / `answer-math` | same identifiers |

## Consequences and follow-ups (iE5-S6a)

- **Lists, quotes, tables, links, wiki-links and citations** are flattened to text in the prototype; add their markers,
  `Grid` tables and link runs.
- **Notes math rules:** add the remark-math `$` rule that Android uses for `bodyNormalized` (the server writes
  `\( x \)` as `$ x $`), and lift `\[ … \]` to block math as Android's `normalizeMathDelimiters` does for chat.
- **Wide inline formulas are clipped**: an image cannot break across lines. Scale it to the available width or promote
  it to a block.
- **Block math is an image**, not an `MTMathUILabel` representable as `docs/spec/architecture.md` §8 sketched: one code
  path for inline and block, cacheable and visible to snapshot tests. A wide equation scrolls horizontally. Formulas are
  not selectable.
- **Performance:** parsing runs inside `body`. Cache blocks and paragraphs per message, and re-render only the last
  block while an answer streams.
- **VoiceOver** reads a paragraph with formulas as its text with the LaTeX sources in place.
