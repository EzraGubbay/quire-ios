import Foundation
import Testing

@testable import QuireTestSupport

@Suite("Fixture server", .timeLimit(.minutes(1)))
struct FixtureServerTests {
    /// Starts a server, runs `body`, and always stops it.
    private func withServer(_ body: (FixtureServer) async throws -> Void) async throws {
        let server = FixtureServer()
        try await server.start()
        do {
            try await body(server)
        } catch {
            await server.stop()
            throw error
        }
        await server.stop()
    }

    private func send(
        _ server: FixtureServer, _ method: String = "GET", _ path: String, headers: [String: String] = [:],
        body: Data? = nil
    ) async throws -> (HTTPURLResponse, Data) {
        let url = try #require(URL(string: path, relativeTo: server.baseURL))
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalAndRemoteCacheData, timeoutInterval: 10)
        request.httpMethod = method
        request.httpBody = body
        for (name, value) in headers { request.setValue(value, forHTTPHeaderField: name) }
        let (data, response) = try await URLSession.shared.data(for: request)
        return (try #require(response as? HTTPURLResponse), data)
    }

    private func text(_ data: Data) -> String {
        String(bytes: data, encoding: .utf8) ?? "<not UTF-8>"
    }

    @Test func listensOnLoopback() async throws {
        try await withServer { server in
            #expect(server.baseURL.host() == "127.0.0.1")
            #expect((server.baseURL.port ?? 0) > 0)
        }
    }

    @Test func routesByMethodAndPathSuffix() async throws {
        try await withServer { server in
            server.serve("GET", "courses", with: .json(Data("[1]".utf8)))
            server.serve("POST", "courses", with: .json(Data("[2]".utf8), status: 201))

            let (get, getBody) = try await send(server, "GET", "/api/mobile/v1/courses?x=1")
            let (post, postBody) = try await send(server, "POST", "/api/mobile/v1/courses", body: Data("{}".utf8))

            #expect(get.statusCode == 200)
            #expect(get.value(forHTTPHeaderField: "Content-Type") == "application/json")
            #expect(getBody == Data("[1]".utf8))
            #expect(post.statusCode == 201)
            #expect(postBody == Data("[2]".utf8))
            #expect(server.unmatched.isEmpty)
        }
    }

    @Test func longestMatchingPathWinsAndSegmentsAreWhole() async throws {
        try await withServer { server in
            server.serve("GET", "files", with: .json(Data("short".utf8)))
            server.serve("GET", "courses/a/files", with: .json(Data("long".utf8)))

            let (_, long) = try await send(server, "GET", "/v1/courses/a/files")
            let (_, short) = try await send(server, "GET", "/v1/courses/b/files")
            let (partialSegment, _) = try await send(server, "GET", "/v1/profiles")

            #expect(long == Data("long".utf8))
            #expect(short == Data("short".utf8))
            #expect(partialSegment.statusCode == 500)
        }
    }

    @Test(arguments: ["", "/"])
    func emptyRoutePathMatchesOnlyTheRoot(path: String) async throws {
        try await withServer { server in
            server.serve("GET", path, with: .json(Data("root".utf8)))

            let (root, body) = try await send(server, "GET", "/")
            let (other, _) = try await send(server, "GET", "/api/mobile/v1/me")

            #expect(root.statusCode == 200)
            #expect(body == Data("root".utf8))
            #expect(other.statusCode == 500)
            #expect(server.unmatched == ["GET /api/mobile/v1/me"])
        }
    }

    @Test func queuedResponsesComeFirstInOrder() async throws {
        try await withServer { server in
            server.serve("GET", "me", with: .json(Data("after".utf8)))
            server.enqueue("GET", "me", .json(Data("first".utf8)))
            server.enqueue("GET", "me", .json(Data("second".utf8)))

            var bodies: [String] = []
            for _ in 0..<3 {
                let (_, body) = try await send(server, "GET", "/me")
                bodies.append(text(body))
            }

            #expect(bodies == ["first", "second", "after"])
        }
    }

    @Test func unmatchedRequestIs500AndReported() async throws {
        try await withServer { server in
            server.serve("GET", "courses", with: .json(Data("[]".utf8)))
            server.enqueue("GET", "once", .json(Data("1".utf8)))
            #expect(server.unmatchedReport == nil)

            _ = try await send(server, "GET", "/once")
            let (exhausted, _) = try await send(server, "GET", "/once")
            let (wrongMethod, body) = try await send(server, "DELETE", "/api/courses")

            #expect(exhausted.statusCode == 500)
            #expect(wrongMethod.statusCode == 500)
            #expect(text(body).contains("unmatched_request"))
            #expect(server.unmatched == ["GET /once", "DELETE /api/courses"])
            let report = try #require(server.unmatchedReport)
            #expect(report.contains("GET /once"))
            #expect(report.contains("DELETE /api/courses"))
        }
    }

    @Test func recordsRequestsWithHeadersAndBody() async throws {
        try await withServer { server in
            server.serve("POST", "pair", with: .json(Data("{}".utf8)))

            _ = try await send(
                server, "POST", "/v1/pair?a=b", headers: ["Authorization": "Bearer t"], body: Data("hi".utf8))
            let request = try await server.waitForRequest("POST", "pair", timeout: .seconds(5))

            #expect(request.path == "/v1/pair")
            #expect(request.query["a"] == "b")
            #expect(request.header("authorization") == "Bearer t")
            #expect(request.body == Data("hi".utf8))
        }
    }

    @Test func waitForRequestGivesUp() async throws {
        try await withServer { server in
            await #expect(throws: FixtureServerError.self) {
                try await server.waitForRequest("GET", "never", timeout: .milliseconds(100))
            }
        }
    }

    private let file = Data("0123456789".utf8)

    private func withFile(_ body: (FixtureServer) async throws -> Void) async throws {
        try await withServer { server in
            server.serve("GET", "content", with: .file(file, contentType: "application/pdf", etag: "\"v1\""))
            try await body(server)
        }
    }

    @Test func fileCarriesValidators() async throws {
        try await withFile { server in
            let (response, data) = try await send(server, "GET", "/content")

            #expect(response.statusCode == 200)
            #expect(data == file)
            #expect(response.value(forHTTPHeaderField: "ETag") == "\"v1\"")
            #expect(response.value(forHTTPHeaderField: "Accept-Ranges") == "bytes")
            #expect(response.value(forHTTPHeaderField: "Content-Type") == "application/pdf")
        }
    }

    @Test(arguments: ["\"v1\"", "W/\"v1\"", "\"old\", \"v1\"", "*"])
    func matchingIfNoneMatchIs304(value: String) async throws {
        try await withFile { server in
            let (response, data) = try await send(server, "GET", "/content", headers: ["If-None-Match": value])

            #expect(response.statusCode == 304)
            #expect(data.isEmpty)
        }
    }

    @Test(arguments: [
        ("bytes=2-4", "234", "bytes 2-4/10"),
        ("bytes=7-", "789", "bytes 7-9/10"),
        ("bytes=-3", "789", "bytes 7-9/10"),
        ("bytes=8-99", "89", "bytes 8-9/10"),
    ])
    func rangeIs206(range: String, expected: String, contentRange: String) async throws {
        try await withFile { server in
            let (response, data) = try await send(
                server, "GET", "/content", headers: ["Range": range, "If-Range": "\"v1\""])

            #expect(response.statusCode == 206)
            #expect(text(data) == expected)
            #expect(response.value(forHTTPHeaderField: "Content-Range") == contentRange)
        }
    }

    @Test func staleIfRangeReturnsTheWholeFile() async throws {
        try await withFile { server in
            let (response, data) = try await send(
                server, "GET", "/content", headers: ["Range": "bytes=2-", "If-Range": "\"old\""])

            #expect(response.statusCode == 200)
            #expect(data == file)
        }
    }

    @Test func rangePastTheEndIs416() async throws {
        try await withFile { server in
            let (response, _) = try await send(server, "GET", "/content", headers: ["Range": "bytes=10-"])

            #expect(response.statusCode == 416)
            #expect(response.value(forHTTPHeaderField: "Content-Range") == "bytes */10")
        }
    }

    @Test func ndjsonArrivesLineByLineAtThePacedRate() async throws {
        let lines = ["{\"type\":\"user\"}", "{\"type\":\"delta\"}", "{\"type\":\"done\"}"]
        let body = Data(lines.map { $0 + "\n" }.joined().utf8)
        try await withServer { server in
            server.serve(
                "POST", "messages", with: .ndjson(body, pacing: .init(bytesPerChunk: 8, interval: .milliseconds(50))))
            var request = URLRequest(url: server.baseURL.appending(path: "messages"))
            request.httpMethod = "POST"

            let clock = ContinuousClock()
            let start = clock.now
            let (bytes, response) = try await URLSession.shared.bytes(for: request)
            var received: [String] = []
            var firstLine: Duration?
            for try await line in bytes.lines {
                if firstLine == nil { firstLine = clock.now - start }
                received.append(line)
            }
            let total = clock.now - start

            #expect((response as? HTTPURLResponse)?.value(forHTTPHeaderField: "Content-Type") == "application/x-ndjson")
            #expect(received == lines)
            // 47 bytes in 8-byte chunks is six chunks, so five pauses; the first line is out after two of them.
            #expect(total >= .milliseconds(250))
            #expect(try #require(firstLine) < total - .milliseconds(100))
        }
    }

    @Test func fixtureDirectoryLoadsByName() throws {
        let folder = FileManager.default.temporaryDirectory
            .appending(path: UUID().uuidString, directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        try Data("{}".utf8).write(to: folder.appending(path: "me.json"))

        let fixtures = FixtureDirectory(url: folder)

        #expect(try fixtures.data("me.json") == Data("{}".utf8))
        #expect(throws: (any Error).self) { try fixtures.data("missing.json") }
    }
}
