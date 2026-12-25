import CoreText
import SwiftUI

/// Literata, the web and Android reading face (SIL Open Font License 1.1, `Resources/Fonts/Literata-OFL.txt`).
/// It ships in this package and is registered at run time, so the app needs no `UIAppFonts` entry.
enum ReadingFont {
    static let postScriptName = "Literata-Regular"
    static let italicPostScriptName = "Literata-Italic"

    /// The point size of the system body style at the default Dynamic Type size.
    private static let bodySize: CGFloat = 17

    static var resourceBundle: Bundle { .module }

    /// Registers both faces on first use.
    static let isAvailable: Bool = register(from: resourceBundle)

    static func register(from bundle: Bundle) -> Bool {
        [postScriptName, italicPostScriptName].allSatisfy { name in
            // The upright file is named after the family; only the italic file carries its style suffix.
            let file = name == postScriptName ? "Literata" : name
            guard let url = bundle.url(forResource: file, withExtension: "ttf") else { return false }
            var error: Unmanaged<CFError>?
            if CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) { return true }
            guard let error = error?.takeRetainedValue() else { return false }
            return CFErrorGetCode(error) == CTFontManagerError.alreadyRegistered.rawValue
        }
    }

    /// Literata scaled with the body text style, or the system serif if registration failed.
    static func body(isAvailable: Bool) -> Font {
        isAvailable
            ? .custom(postScriptName, size: bodySize, relativeTo: .body)
            : .system(.body, design: .serif)
    }
}
