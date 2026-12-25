import Foundation
import QuireCore
import QuireTestSupport
import Testing

/// Every `postMessage.200.*.ndjson` contract fixture, fed to the decoder in random chunk sizes.
/// Lives in QuireAPITests because that target can read the fixtures; the decoder is `QuireCore/Chat`.
struct ChatStreamFixtureTests {
    struct Case: CustomTestStringConvertible, Sendable {
        let fixture: String
        let expected: [ChatEvent]

        var testDescription: String { fixture }
    }

    private static let lecture = Citation(
        n: 1, kind: .document, id: "6f1c2a52-8b0e-4c6a-9d63-2a3a7c1d9e10",
        title: "Lecture 3 - Convolution", pageNo: 7)

    private static func question(_ id: String, _ content: String, _ createdAt: String) -> ChatEvent {
        .user(ChatMessage(id: id, role: "user", content: content, createdAt: createdAt))
    }

    private static func answer(_ id: String, _ content: String, _ createdAt: String) -> ChatEvent {
        .done(ChatMessage(id: id, role: "assistant", content: content, citations: [lecture], createdAt: createdAt))
    }

    private static let convolution = question(
        "c1d2e3f4-0a1b-4c2d-8e3f-4a5b6c7d8e9f", "What is convolution?", "2026-11-03T10:01:00Z")
    private static let settled = answer(
        "7a8b9c0d-1e2f-4a3b-8c4d-5e6f7a8b9c0d", "Convolution slides one signal over another [1].",
        "2026-11-03T10:01:05Z")

    private static let formula =
        #"$$ (f * g)(t) = \int_{-\infty}^{\infty} f(\tau)\, g(t - \tau)\, d\tau $$"#
        + "\n\n- It is commutative\n- See `conv()` [1]."

    static let cases = [
        Case(
            fixture: "postMessage.200.normal.ndjson",
            expected: [convolution, .delta("Convolution slides "), .delta("one signal over another [1]."), settled]),
        Case(fixture: "postMessage.200.replay.ndjson", expected: [convolution, settled]),
        Case(
            fixture: "postMessage.200.error-mid-stream.ndjson",
            expected: [
                convolution, .delta("Convolution slides "),
                .error(
                    ChatError(
                        code: .aiUnavailable, kind: .quota, message: "The AI service is currently unavailable",
                        retryable: false)),
            ]),
        Case(
            fixture: "postMessage.200.error-budget.ndjson",
            expected: [
                question(
                    "c1d2e3f4-0a1b-4c2d-8e3f-4a5b6c7d8e9f", "Summarise the whole course", "2026-11-03T10:01:00Z"),
                .error(
                    ChatError(
                        code: .rateLimited, kind: .budget,
                        message: "System-wide monthly AI budget reached ($25.00 of $25.00). Resets 1 Dec. "
                            + "Raise it in Settings.",
                        retryable: false)),
            ]),
        Case(
            fixture: "postMessage.200.markdown.ndjson",
            expected: [
                question(
                    "d2e3f4a5-1b2c-4d3e-9f4a-5b6c7d8e9f0a", "Explain convolution with the formula",
                    "2026-11-03T10:02:00Z"),
                .delta("## Convolution\n\nConvolution is defined as "),
                .delta(formula),
                answer(
                    "8b9c0d1e-2f3a-4b4c-9d5e-6f7a8b9c0d1e",
                    "## Convolution\n\nConvolution is defined as " + formula, "2026-11-03T10:02:05Z"),
            ]),
    ]

    @Test func everyStreamFixtureHasACase() throws {
        let names = try FileManager.default.contentsOfDirectory(atPath: ContractFixtures.fixturesDirectory.path)
            .filter { $0.hasPrefix("postMessage.200.") && $0.hasSuffix(".ndjson") }
        #expect(Set(names) == Set(Self.cases.map(\.fixture)))
    }

    @Test(arguments: cases)
    func decodesInRandomChunks(testCase: Case) throws {
        let bytes = [UInt8](try ContractFixtures.data(named: testCase.fixture))
        // A failure names its seed: rerun with that seed alone to reproduce it.
        for seed in UInt64(0)..<200 {
            var generator = SplitMix64(state: seed)
            let largest = seed.isMultiple(of: 2) ? 7 : 300
            var decoder = NDJSONChatDecoder()
            var events: [ChatEvent] = []
            var start = 0
            while start < bytes.count {
                let end = min(bytes.count, start + Int.random(in: 1...largest, using: &generator))
                events += decoder.consume(bytes[start..<end])
                start = end
            }
            events += decoder.finish()
            #expect(events == testCase.expected, "seed \(seed)")
            #expect(decoder.didReachTerminalEvent, "seed \(seed)")
        }
    }
}

private struct SplitMix64: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
