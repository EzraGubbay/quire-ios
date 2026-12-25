import QuireCore
import Testing

/// Mirrors Android's `ServerUrlTest` (the transport rule `PairUriParser` applies).
@Suite("ServerURL")
struct ServerURLTests {
    struct Case: Sendable, CustomTestStringConvertible {
        let raw: String
        /// Allowed with `allowCleartextLocal` false, then true.
        let strict: Bool
        let debug: Bool
        var testDescription: String { raw.debugDescription }
    }

    static let cases: [Case] = [
        Case(raw: "https://quire.example.com", strict: true, debug: true),
        Case(raw: "http://localhost:8080", strict: false, debug: true),
        Case(raw: "http://127.0.0.1", strict: false, debug: true),
        Case(raw: "http://10.0.2.2:3000", strict: false, debug: true),
        Case(raw: "http://[::1]:8080", strict: false, debug: true),
        Case(raw: "http://quire.example.com", strict: false, debug: false),
        Case(raw: "ftp://quire.example.com", strict: false, debug: false),
        Case(raw: "https://", strict: false, debug: false),
        Case(raw: "https://a b.example.com", strict: false, debug: false),
        Case(raw: "https://q.example.com:99999", strict: false, debug: false),
        Case(raw: "not a url", strict: false, debug: false),
    ]

    @Test("HTTPS always; cleartext only for local hosts in debug", arguments: cases)
    func isAllowed(row: Case) {
        #expect(ServerURL.isAllowed(row.raw, allowCleartextLocal: false) == row.strict)
        #expect(ServerURL.isAllowed(row.raw, allowCleartextLocal: true) == row.debug)
    }
}
