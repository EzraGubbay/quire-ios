import Foundation

/// The outcome of reading a pairing link.
public enum PairURIResult: Sendable, Equatable {
    case valid(serverURL: String, code: String)
    case invalid(Reason)

    public enum Reason: Sendable, Equatable {
        case notPairURI
        case missingServer
        case missingCode
        case insecureServer
    }
}

/// Parses `quire://pair?server=<url>&code=<8 chars>` (from a scanned QR or a deep link). A port of Android's
/// `PairUriParser`, including `java.net.URI`'s strictness and `URLDecoder`'s `+` handling.
public enum PairURIParser {
    private static let codeLength = 8
    /// ASCII characters a URI may not contain unencoded.
    private static let illegal = CharacterSet(charactersIn: " \"<>\\^`{|}").union(.controlCharacters)

    public static func parse(_ raw: String, allowCleartextLocal: Bool = false) -> PairURIResult {
        guard let params = queryParameters(raw.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return .invalid(.notPairURI)
        }
        return validate(server: params["server"], code: params["code"], allowCleartextLocal: allowCleartextLocal)
    }

    /// Validates already-extracted `server` / `code` values (e.g. from a navigation deep-link argument).
    public static func validate(
        server: String?,
        code: String?,
        allowCleartextLocal: Bool = false
    ) -> PairURIResult {
        let server = server?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let code = code?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        if server.isEmpty { return .invalid(.missingServer) }
        if !isWellFormed(code: code) { return .invalid(.missingCode) }
        if !ServerURL.isAllowed(server, allowCleartextLocal: allowCleartextLocal) {
            return .invalid(.insecureServer)
        }
        return .valid(serverURL: server, code: code)
    }

    private static func isWellFormed(code: String) -> Bool {
        code.utf8.count == codeLength && code.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
    }

    /// Query parameters when `raw` is a `quire://pair` URI, else `nil`.
    private static func queryParameters(_ raw: String) -> [String: String]? {
        guard raw.rangeOfCharacter(from: illegal) == nil, hasValidEscapes(raw),
            let parts = URLComponents(string: raw),
            parts.scheme?.lowercased() == "quire", parts.host?.lowercased() == "pair"
        else { return nil }
        var parameters: [String: String] = [:]
        for pair in (parts.percentEncodedQuery ?? "").split(separator: "&") {
            guard let separator = pair.firstIndex(of: "=") else { continue }
            parameters[decode(pair[..<separator])] = decode(pair[pair.index(after: separator)...])
        }
        return parameters
    }

    /// Every `%` starts a two-digit hexadecimal escape.
    private static func hasValidEscapes(_ text: String) -> Bool {
        text.split(separator: "%", omittingEmptySubsequences: false).dropFirst().allSatisfy { chunk in
            chunk.count >= 2 && chunk.prefix(2).allSatisfy(\.isHexDigit)
        }
    }

    /// Form decoding: `+` is a space. Bytes that are not UTF-8 decode to nothing, so the value counts as missing.
    private static func decode(_ text: Substring) -> String {
        text.replacingOccurrences(of: "+", with: " ").removingPercentEncoding ?? ""
    }
}
