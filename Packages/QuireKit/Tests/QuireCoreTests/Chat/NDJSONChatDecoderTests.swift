import Testing

@testable import QuireCore

/// Twin of Android's `NdjsonChatParserTest`, plus the chunk-boundary cases okio handles there for free.
/// The contract fixture cases live in `QuireAPITests/Chat`, the test target that can read the fixtures.
struct NDJSONChatDecoderTests {
    private func decode(_ text: String) -> (events: [ChatEvent], terminal: Bool) {
        var decoder = NDJSONChatDecoder()
        var events = decoder.consume(Array(text.utf8))
        events += decoder.finish()
        return (events, decoder.didReachTerminalEvent)
    }

    private func error(_ line: String) throws -> ChatError {
        guard case .error(let error) = try #require(decode(line).events.first) else {
            throw NotAnError()
        }
        return error
    }

    private struct NotAnError: Error {}

    @Test func serverRetryableWinsOverKind() throws {
        let line = #"{"type":"error","code":"rate_limited","message":"x","kind":"budget","retryable":true}"#
        let budget = try error(line)
        #expect(budget.retryable)
        #expect(try !error(#"{"type":"error","code":"internal","message":"x","retryable":false}"#).retryable)
    }

    @Test(arguments: [
        (#"{"type":"error","code":"rate_limited","message":"x","kind":"budget"}"#, false),
        (#"{"type":"error","code":"internal","message":"x"}"#, true),
        (#"{"type":"error","code":"internal","message":"x","retryable":null}"#, true),
        (#"{"type":"error","code":"internal","message":"x","retryable":"maybe"}"#, true),
        (#"{"type":"error","code":"internal","message":"x","kind":"weird"}"#, true),
    ])
    func absentOrNonBooleanRetryableFallsBackToLegacyRule(line: String, expected: Bool) throws {
        #expect(try error(line).retryable == expected)
    }

    @Test func missingKindStaysNil() throws {
        #expect(try error(#"{"type":"error","code":"internal","message":"x"}"#).kind == nil)
    }

    @Test func codeOutsideEnumMapsToUnknown() throws {
        #expect(try error(#"{"type":"error","code":"brand_new","message":"x"}"#).code == .unknown)
        #expect(try error(#"{"type":"error","message":"x"}"#).code == .unknown)
    }

    @Test func malformedBlankAndUnknownLinesAreSkipped() {
        let lines = [
            "not json",
            "",
            "[1,2]",
            #"{"type":"future","x":1}"#,
            #"{"x":1}"#,
            #"{"type":7}"#,
            #"{"type":"user"}"#,
            #"{"type":"done","message":{"id":"m"}}"#,
            #"{"type":"delta""#,
            #"{"type":"delta","text":"ok"}"#,
        ]
        let result = decode(lines.joined(separator: "\n") + "\n")
        #expect(result.events == [.delta("ok")])
        #expect(!result.terminal)
    }

    @Test func stopsAtFirstTerminalEvent() {
        var decoder = NDJSONChatDecoder()
        let first = decoder.consume(
            Array("{\"type\":\"error\",\"code\":\"internal\",\"message\":\"m\"}\n{\"type\":\"delta\"}\n".utf8))
        #expect(first == [.error(ChatError(code: .internalError, kind: nil, message: "m", retryable: true))])
        #expect(decoder.didReachTerminalEvent)
        #expect(decoder.consume(Array("{\"type\":\"delta\",\"text\":\"late\"}\n".utf8)).isEmpty)
        #expect(decoder.finish().isEmpty)
    }

    @Test func eventIsEmittedAsSoonAsItsLineIsComplete() {
        var decoder = NDJSONChatDecoder()
        #expect(decoder.consume(Array(#"{"type":"delta","text":"a"}"#.utf8)).isEmpty)
        #expect(decoder.consume(Array("\n".utf8)) == [.delta("a")])
    }

    @Test func lastLineWithoutNewlineIsParsedOnce() {
        var decoder = NDJSONChatDecoder()
        #expect(decoder.consume(Array(#"{"type":"delta","text":"a"}"#.utf8)).isEmpty)
        #expect(decoder.finish() == [.delta("a")])
        #expect(decoder.finish().isEmpty)
    }

    @Test func crlfLineEndingsAreAccepted() {
        #expect(decode("{\"type\":\"delta\",\"text\":\"a\"}\r\n\r\n").events == [.delta("a")])
    }

    @Test func invalidUtf8IsReplacedNotDropped() {
        var decoder = NDJSONChatDecoder()
        let bytes = Array(#"{"type":"delta","text":"a"#.utf8) + [0xFF] + Array("\"}\n".utf8)
        #expect(decoder.consume(bytes) == [.delta("a\u{FFFD}")])
    }

    /// U+2028 is legal unescaped inside a JSON string: only `\n` ends a line.
    @Test func unicodeLineSeparatorDoesNotSplitALine() {
        let text = "a\u{2028}b"
        #expect(decode("{\"type\":\"delta\",\"text\":\"\(text)\"}\n").events == [.delta(text)])
    }

    /// Hebrew (2 bytes per letter), a 3-byte sign and a 4-byte emoji, cut at every byte offset.
    @Test func multiByteCharactersSurviveEverySplitPoint() {
        let text = "שלום ∫ 👩‍🔬"
        let bytes = Array("{\"type\":\"delta\",\"text\":\"\(text)\"}\n".utf8)
        for split in 0...bytes.count {
            var decoder = NDJSONChatDecoder()
            var events = decoder.consume(bytes[..<split])
            events += decoder.consume(bytes[split...])
            #expect(events == [.delta(text)], "split at byte \(split)")
        }
    }

    @Test func byteAtATime() {
        var decoder = NDJSONChatDecoder()
        var events: [ChatEvent] = []
        for byte in Array("{\"type\":\"delta\",\"text\":\"שלום\"}\n".utf8) {
            events += decoder.consume(CollectionOfOne(byte))
        }
        #expect(events == [.delta("שלום")])
    }
}
