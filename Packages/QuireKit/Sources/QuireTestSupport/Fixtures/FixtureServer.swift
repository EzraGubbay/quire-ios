import FlyingFox
import Foundation
import Synchronization

/// A request the server received.
public struct RecordedRequest: Sendable {
    public let method: String
    public let path: String
    public let query: [String: String]
    public let headers: [String: String]
    public let body: Data

    public func header(_ name: String) -> String? {
        headers.first { $0.key.caseInsensitiveCompare(name) == .orderedSame }?.value
    }
}

public enum FixtureServerError: Error {
    case notListening
    case noRequest(String)
}

/// The strict HTTP server journeys run against, on `127.0.0.1` and a random port
/// (docs/spec/testing-and-release.md §2). It routes by method and path: a route answers every request whose path
/// ends with its path segments (query ignored), and the longest matching path wins. Anything unrouted is answered
/// 500 at once and listed in `unmatchedReport`, which the test must fail on.
public final class FixtureServer: Sendable {
    private struct RouteKey: Hashable {
        let method: String
        let segments: [Substring]
    }

    private struct Route {
        var queued: [FixtureResponse] = []
        var sticky: FixtureResponse?
    }

    private struct State {
        var routes: [RouteKey: Route] = [:]
        var requests: [RecordedRequest] = []
        var unmatched: [String] = []
        var server: HTTPServer?
        var running: Task<Void, any Error>?
        var port: UInt16?
    }

    private let state = Mutex(State())

    public init() {}

    /// The origin to hand the app. Valid between `start()` and `stop()`.
    public var baseURL: URL {
        var components = URLComponents()
        components.scheme = "http"
        components.host = "127.0.0.1"
        components.port = state.withLock { $0.port }.map(Int.init)
        return components.url ?? URL(filePath: "/")
    }

    public var requests: [RecordedRequest] { state.withLock { $0.requests } }

    /// `METHOD /path` of every request nothing could answer, oldest first.
    public var unmatched: [String] { state.withLock { $0.unmatched } }

    /// The failure message for unmatched requests, or `nil` when there were none.
    public var unmatchedReport: String? {
        let lines = unmatched
        guard !lines.isEmpty else { return nil }
        return "FixtureServer: \(lines.count) unmatched request(s), answered 500:\n  " + lines.joined(separator: "\n  ")
    }

    /// Answers every `method` request for `path` with `response`, replacing an earlier one.
    public func serve(_ method: String, _ path: String, with response: FixtureResponse) {
        state.withLock { $0.routes[Self.key(method, path), default: Route()].sticky = response }
    }

    /// Answers one `method` request for `path`, before anything given to `serve`; queued responses go out in order.
    public func enqueue(_ method: String, _ path: String, _ response: FixtureResponse) {
        state.withLock { $0.routes[Self.key(method, path), default: Route()].queued.append(response) }
    }

    /// The first recorded request for this method and path, waiting up to `timeout` for it to arrive.
    @discardableResult
    public func waitForRequest(_ method: String, _ path: String, timeout: Duration) async throws -> RecordedRequest {
        let key = Self.key(method, path)
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        while true {
            if let match = requests.first(where: { $0.method == key.method && Self.path($0.path, endsWith: key) }) {
                return match
            }
            guard clock.now < deadline else { throw FixtureServerError.noRequest("\(method) \(path)") }
            try await Task.sleep(for: .milliseconds(20))
        }
    }

    public func start() async throws {
        let server = HTTPServer(
            address: try sockaddr_in.inet(ip4: "127.0.0.1", port: 0),
            logger: .disabled,
            handler: ClosureHTTPHandler { [weak self] request in
                guard let self else { return HTTPResponse(statusCode: .internalServerError) }
                return try await respond(to: request)
            }
        )
        let running = Task { try await server.run() }
        try await server.waitUntilListening()
        guard case .ip4(_, let port) = await server.listeningAddress else {
            running.cancel()
            throw FixtureServerError.notListening
        }
        state.withLock {
            $0.server = server
            $0.running = running
            $0.port = port
        }
    }

    public func stop() async {
        let (server, running) = state.withLock { state in
            defer { (state.server, state.running) = (nil, nil) }
            return (state.server, state.running)
        }
        await server?.stop(timeout: 0)
        running?.cancel()
    }

    private func respond(to request: HTTPRequest) async throws -> HTTPResponse {
        let recorded = RecordedRequest(
            method: request.method.rawValue,
            path: request.path,
            query: Dictionary(request.query.map { ($0.name, $0.value) }) { first, _ in first },
            headers: Dictionary(request.headers.map { ($0.key.rawValue, $0.value) }) { first, _ in first },
            body: try await request.bodyData
        )
        let response = state.withLock { Self.route(recorded, in: &$0) }.answering(recorded)
        return Self.httpResponse(response)
    }

    private static func route(_ request: RecordedRequest, in state: inout State) -> FixtureResponse {
        state.requests.append(request)
        let best = state.routes
            .filter { key, route in
                key.method == request.method && path(request.path, endsWith: key)
                    && (!route.queued.isEmpty || route.sticky != nil)
            }
            .max { $0.key.segments.count < $1.key.segments.count }
        if let key = best?.key, var route = best?.value {
            if !route.queued.isEmpty {
                let next = route.queued.removeFirst()
                state.routes[key] = route
                return next
            }
            if let sticky = route.sticky { return sticky }
        }
        let line = "\(request.method) \(request.path)"
        state.unmatched.append(line)
        // 500, not 401 or 404: those sign the app out or drop downloads, which would hide the real failure.
        let envelope: [String: Any] = [
            "error": ["code": "unmatched_request", "message": "FixtureServer: no route for \(line)"]
        ]
        return .json((try? JSONSerialization.data(withJSONObject: envelope)) ?? Data(), status: 500)
    }

    private static func key(_ method: String, _ path: String) -> RouteKey {
        RouteKey(method: method.uppercased(), segments: path.split(separator: "/"))
    }

    /// An empty route path matches only `/` itself, never every path (as Android's `endsWith("/")` does).
    private static func path(_ path: String, endsWith key: RouteKey) -> Bool {
        let segments = path.split(separator: "/")
        guard !key.segments.isEmpty else { return segments.isEmpty }
        return segments.suffix(key.segments.count).elementsEqual(key.segments)
    }

    private static func httpResponse(_ response: FixtureResponse) -> HTTPResponse {
        var headers = HTTPHeaders()
        for (name, value) in response.headers { headers[HTTPHeader(name)] = value }
        let phrase = HTTPURLResponse.localizedString(forStatusCode: response.status)
        let status = HTTPStatusCode(response.status, phrase: phrase)
        guard let pacing = response.pacing else {
            return HTTPResponse(statusCode: status, headers: headers, body: response.body)
        }
        let paced = PacedBytes(data: response.body, pacing: pacing)
        return HTTPResponse(statusCode: status, headers: headers, body: HTTPBodySequence(from: paced))
    }
}
