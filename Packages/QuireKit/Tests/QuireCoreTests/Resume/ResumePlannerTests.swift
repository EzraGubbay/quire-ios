import QuireCore
import Testing

/// Mirrors Android's `ResumePlannerTest`. Android's `UNKNOWN_TOTAL` (-1) is `nil` here.
@Suite("ResumePlanner")
struct ResumePlannerTests {
    struct PlanCase: Sendable {
        let partBytes: Int64
        let etag: String?
        let expected: RangeRequest
    }

    static let plans: [PlanCase] = [
        PlanCase(partBytes: 0, etag: nil, expected: RangeRequest(range: nil, ifRange: nil)),
        PlanCase(partBytes: 0, etag: "\"abc\"", expected: RangeRequest(range: nil, ifRange: nil)),
        PlanCase(partBytes: 1024, etag: "\"abc\"", expected: RangeRequest(range: "bytes=1024-", ifRange: "\"abc\"")),
        PlanCase(partBytes: 1024, etag: nil, expected: RangeRequest(range: nil, ifRange: nil)),
        PlanCase(partBytes: 1024, etag: " ", expected: RangeRequest(range: nil, ifRange: nil)),
    ]

    @Test("builds Range / If-Range only when a validator exists", arguments: plans)
    func plan(row: PlanCase) {
        #expect(ResumePlanner.plan(partBytes: row.partBytes, etag: row.etag) == row.expected)
    }

    struct ResponseCase: Sendable {
        let status: Int
        let contentRange: String?
        let contentLength: Int64
        let partBytes: Int64
        let expected: ResumeOutcome
    }

    static let responses: [ResponseCase] = [
        ResponseCase(
            status: 200, contentRange: nil, contentLength: 500, partBytes: 100, expected: .restart(total: 500)),
        ResponseCase(status: 200, contentRange: nil, contentLength: -1, partBytes: 0, expected: .restart(total: nil)),
        ResponseCase(
            status: 206, contentRange: "bytes 100-499/500", contentLength: 400, partBytes: 100,
            expected: .append(total: 500)),
        ResponseCase(
            status: 206, contentRange: "bytes 100-499/*", contentLength: 400, partBytes: 100,
            expected: .append(total: nil)),
        ResponseCase(
            status: 206, contentRange: " bytes 100-499/* ", contentLength: 400, partBytes: 100,
            expected: .append(total: nil)),
        ResponseCase(
            status: 206, contentRange: "bytes 0-499/500", contentLength: 500, partBytes: 100, expected: .unsatisfiable),
        ResponseCase(
            status: 206, contentRange: "bytes 0-499/500", contentLength: 500, partBytes: 0, expected: .unsatisfiable),
        ResponseCase(status: 206, contentRange: nil, contentLength: 400, partBytes: 100, expected: .unsatisfiable),
        ResponseCase(
            status: 206, contentRange: "garbage", contentLength: 400, partBytes: 100, expected: .unsatisfiable),
        ResponseCase(status: 416, contentRange: nil, contentLength: -1, partBytes: 100, expected: .unsatisfiable),
        ResponseCase(status: 404, contentRange: nil, contentLength: -1, partBytes: 0, expected: .unexpected(code: 404)),
    ]

    @Test("decides append, restart or start over from the response", arguments: responses)
    func interpret(row: ResponseCase) {
        let outcome = ResumePlanner.interpret(
            status: row.status, contentRange: row.contentRange, contentLength: row.contentLength,
            partBytes: row.partBytes)
        #expect(outcome == row.expected)
    }
}
