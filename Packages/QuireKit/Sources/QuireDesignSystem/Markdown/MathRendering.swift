import SwiftMath
import SwiftUI

/// A typeset formula: a template image (so it takes the surrounding foreground colour, light and dark) and how far it
/// reaches below the text baseline.
struct RenderedMath {
    let image: Image
    let depth: CGFloat
}

@MainActor
enum MathRenderer {
    private final class Entry {
        let math: RenderedMath?

        init(_ math: RenderedMath?) { self.math = math }
    }

    private static let cache = NSCache<NSString, Entry>()

    /// Nil when SwiftMath cannot parse the source; callers then show the source.
    static func render(_ latex: String, fontSize: CGFloat, display: Bool) -> RenderedMath? {
        let key = "\(display)|\(fontSize)|\(latex)" as NSString
        if let cached = cache.object(forKey: key) { return cached.math }
        let math = typeset(latex, fontSize: fontSize, display: display)
        cache.setObject(Entry(math), forKey: key)
        return math
    }

    private static func typeset(_ latex: String, fontSize: CGFloat, display: Bool) -> RenderedMath? {
        var renderer = MathImage(
            latex: latex, fontSize: fontSize, textColor: .black, labelMode: display ? .display : .text,
            textAlignment: .left
        )
        let (error, rendered, layout) = renderer.asImage()
        guard error == nil, let rendered, let layout else { return nil }
        // `MathImage` centres a formula shorter than half the font size in a taller box; undo that to find the
        // baseline, which is `depth` points above the bottom of the image.
        let height = max(layout.ascent + layout.descent, fontSize / 2)
        let depth = (rendered.size.height - height) / 2 + layout.descent
        #if canImport(UIKit)
            let image = Image(uiImage: rendered)
        #else
            let image = Image(nsImage: rendered)
        #endif
        return RenderedMath(image: image.renderingMode(.template), depth: depth)
    }
}
