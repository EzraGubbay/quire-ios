import Foundation

/// What the fixture server answers with.
public struct FixtureResponse: Sendable {
    /// Slows a body down, so a client really observes it arriving in pieces (chat streams, the stop button).
    public struct Pacing: Sendable {
        public var bytesPerChunk: Int
        public var interval: Duration

        public init(bytesPerChunk: Int = 16, interval: Duration = .milliseconds(20)) {
            self.bytesPerChunk = max(1, bytesPerChunk)
            self.interval = interval
        }
    }

    public var status: Int
    public var headers: [String: String]
    public var body: Data
    public var pacing: Pacing?

    public init(status: Int = 200, headers: [String: String] = [:], body: Data = Data(), pacing: Pacing? = nil) {
        self.status = status
        self.headers = headers
        self.body = body
        self.pacing = pacing
    }

    public static func json(_ body: Data, status: Int = 200) -> Self {
        Self(status: status, headers: ["Content-Type": "application/json"], body: body)
    }

    /// A chat stream: one JSON event per line, delivered chunked and paced.
    public static func ndjson(_ body: Data, pacing: Pacing = Pacing()) -> Self {
        Self(headers: ["Content-Type": "application/x-ndjson"], body: body, pacing: pacing)
    }

    /// File content with a strong `etag` (quotes included). The server then honours `Range`, `If-Range` and
    /// `If-None-Match` for it.
    public static func file(_ body: Data, contentType: String, etag: String, filename: String? = nil) -> Self {
        var headers = ["Content-Type": contentType, "ETag": etag, "Accept-Ranges": "bytes"]
        if let filename { headers["Content-Disposition"] = "inline; filename=\"\(filename)\"" }
        return Self(headers: headers, body: body)
    }

    /// Applies the request's conditional and range headers, as the content endpoint does. Only a `200` with an
    /// `ETag` is affected.
    func answering(_ request: RecordedRequest) -> Self {
        guard status == 200, let etag = headers["ETag"], request.method == "GET" || request.method == "HEAD" else {
            return self
        }
        if let condition = request.header("If-None-Match"), Self.matches(condition, etag: etag) {
            return Self(status: 304, headers: ["ETag": etag])
        }
        let ifRange = request.header("If-Range")
        guard let range = request.header("Range"), ifRange == nil || ifRange == etag,
            let requested = Self.byteRange(range, size: body.count)
        else { return self }

        var partial = self
        switch requested {
        case .unsatisfiable:
            return Self(status: 416, headers: ["ETag": etag, "Content-Range": "bytes */\(body.count)"])
        case .satisfiable(let bounds):
            partial.status = 206
            partial.body = Data(body.dropFirst(bounds.lowerBound).prefix(bounds.count))
            partial.headers["Content-Range"] = "bytes \(bounds.lowerBound)-\(bounds.upperBound)/\(body.count)"
            return partial
        }
    }

    private static func matches(_ condition: String, etag: String) -> Bool {
        condition.split(separator: ",").contains { candidate in
            var value = candidate.trimmingCharacters(in: .whitespaces)
            if value.hasPrefix("W/") { value.removeFirst(2) }
            return value == "*" || value == etag
        }
    }

    private enum ByteRange {
        case satisfiable(ClosedRange<Int>)
        case unsatisfiable
    }

    /// A single `bytes=` range; `nil` (serve the whole body) for anything else.
    private static func byteRange(_ header: String, size: Int) -> ByteRange? {
        guard header.hasPrefix("bytes=") else { return nil }
        let parts = header.dropFirst("bytes=".count).split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return nil }
        if parts[0].isEmpty {
            guard let suffix = Int(parts[1]) else { return nil }
            return suffix > 0 && size > 0 ? .satisfiable(max(0, size - suffix)...(size - 1)) : .unsatisfiable
        }
        guard let start = Int(parts[0]), parts[1].isEmpty || Int(parts[1]) != nil else { return nil }
        let end = Int(parts[1]) ?? size - 1
        guard start < size else { return .unsatisfiable }
        return end >= start ? .satisfiable(start...min(end, size - 1)) : nil
    }
}
