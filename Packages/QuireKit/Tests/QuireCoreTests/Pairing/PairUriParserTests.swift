import QuireCore
import Testing

/// Mirrors Android's `PairUriParserTest`: the same accept/reject table.
@Suite("PairURIParser")
struct PairURIParserTests {
    struct Case: Sendable, CustomTestStringConvertible {
        let raw: String
        var allowCleartextLocal = false
        let expected: PairURIResult
        var testDescription: String { "\(raw.debugDescription) local=\(allowCleartextLocal)" }
    }

    static let cases: [Case] = [
        // valid
        Case(
            raw: "quire://pair?server=https%3A%2F%2Fquire.example.com&code=AbC12345",
            expected: .valid(serverURL: "https://quire.example.com", code: "AbC12345")),
        // unencoded server
        Case(
            raw: "quire://pair?server=https://quire.example.com&code=ABCD2345",
            expected: .valid(serverURL: "https://quire.example.com", code: "ABCD2345")),
        // extra parameters are ignored
        Case(
            raw: "quire://pair?x=1&server=https%3A%2F%2Fq.example.com&code=ABCD2345&y=2",
            expected: .valid(serverURL: "https://q.example.com", code: "ABCD2345")),
        // surrounding whitespace, upper-case scheme and host
        Case(
            raw: "  QUIRE://PAIR?server=https%3A%2F%2Fq.example.com&code=ABCD2345\n",
            expected: .valid(serverURL: "https://q.example.com", code: "ABCD2345")),
        // the last duplicate wins
        Case(
            raw: "quire://pair?code=bad&server=https://q.example.com&code=ABCD2345",
            expected: .valid(serverURL: "https://q.example.com", code: "ABCD2345")),
        Case(raw: "quire://pair?code=ABCD2345", expected: .invalid(.missingServer)),
        Case(raw: "quire://pair?server=+&code=ABCD2345", expected: .invalid(.missingServer)),
        Case(raw: "quire://pair", expected: .invalid(.missingServer)),
        Case(raw: "quire://pair?server=https%3A%2F%2Fq.example.com", expected: .invalid(.missingCode)),
        Case(raw: "quire://pair?server=https%3A%2F%2Fq.example.com&code=short", expected: .invalid(.missingCode)),
        Case(raw: "quire://pair?server=https%3A%2F%2Fq.example.com&code=ABCD23456", expected: .invalid(.missingCode)),
        Case(raw: "quire://pair?server=https%3A%2F%2Fq.example.com&code=ABCD-345", expected: .invalid(.missingCode)),
        Case(raw: "quire://pair?server=http%3A%2F%2Fq.example.com&code=ABCD2345", expected: .invalid(.insecureServer)),
        Case(raw: "quire://pair?server=not+a+url&code=ABCD2345", expected: .invalid(.insecureServer)),
        // cleartext localhost, only when flagged
        Case(
            raw: "quire://pair?server=http%3A%2F%2F10.0.2.2%3A8080&code=ABCD2345", expected: .invalid(.insecureServer)),
        Case(
            raw: "quire://pair?server=http%3A%2F%2F10.0.2.2%3A8080&code=ABCD2345",
            allowCleartextLocal: true,
            expected: .valid(serverURL: "http://10.0.2.2:8080", code: "ABCD2345")),
        // other scheme or host
        Case(
            raw: "https://pair?server=https%3A%2F%2Fq.example.com&code=ABCD2345",
            expected: .invalid(.notPairURI)),
        Case(
            raw: "quire://other?server=https%3A%2F%2Fq.example.com&code=ABCD2345",
            expected: .invalid(.notPairURI)),
        // malformed input
        Case(raw: "", expected: .invalid(.notPairURI)),
        Case(raw: "hello world", expected: .invalid(.notPairURI)),
        Case(raw: "quire://pair?server=%ZZ&code=%", expected: .invalid(.notPairURI)),
        Case(raw: "quire://pair?server=a b&code=ABCD2345", expected: .invalid(.notPairURI)),
    ]

    @Test("parses a scanned or deep-linked pairing URI", arguments: cases)
    func parse(row: Case) {
        #expect(PairURIParser.parse(row.raw, allowCleartextLocal: row.allowCleartextLocal) == row.expected)
    }

    @Test("validates already extracted values")
    func validate() {
        #expect(
            PairURIParser.validate(server: " https://q.example.com ", code: " ABCD2345 ")
                == .valid(serverURL: "https://q.example.com", code: "ABCD2345"))
        #expect(PairURIParser.validate(server: nil, code: nil) == .invalid(.missingServer))
        #expect(PairURIParser.validate(server: "https://q.example.com", code: nil) == .invalid(.missingCode))
    }
}
