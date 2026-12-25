import CoreText
import Foundation
import SwiftUI
import Testing

@testable import QuireDesignSystem

@Suite("Reading font")
struct ReadingFontTests {
    @Test(
        "bundled Literata registers and resolves by PostScript name",
        arguments: [ReadingFont.postScriptName, ReadingFont.italicPostScriptName])
    func registers(name: String) {
        #expect(ReadingFont.isAvailable)
        // CoreText substitutes a system font for an unknown name, so compare the name it actually resolved.
        let font = CTFontCreateWithName(name as CFString, 17, nil)
        #expect(CTFontCopyPostScriptName(font) as String == name)
    }

    @Test("registering twice still reports success")
    func registersTwice() {
        #expect(ReadingFont.register(from: ReadingFont.resourceBundle))
        #expect(ReadingFont.register(from: ReadingFont.resourceBundle))
    }

    @Test("a bundle without the font files reports failure")
    func missingFiles() {
        #expect(!ReadingFont.register(from: Bundle(for: EmptyBundleMarker.self)))
    }

    @Test("the reading style is Literata, with the system serif as fallback")
    func fallback() {
        #expect(ReadingFont.body(isAvailable: false) == Font.system(.body, design: .serif))
        #expect(
            ReadingFont.body(isAvailable: true)
                == Font.custom(ReadingFont.postScriptName, size: 17, relativeTo: .body))
        #expect(QuireFont.reading == ReadingFont.body(isAvailable: true))
    }

    // Dynamic Type only exists on iOS; CI runs this on the Simulator.
    #if os(iOS)
        @Test("reading text grows with Dynamic Type")
        @MainActor
        func scales() throws {
            let large = try height(at: .large)
            let accessibility = try height(at: .accessibility3)
            #expect(Double(accessibility) > Double(large) * 1.5)
        }

        @MainActor
        private func height(at size: DynamicTypeSize) throws -> Int {
            let renderer = ImageRenderer(
                content: Text(verbatim: "Reading").font(QuireFont.reading).environment(\.dynamicTypeSize, size))
            return try #require(renderer.cgImage).height
        }
    #endif
}

private final class EmptyBundleMarker {}
