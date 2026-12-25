import QuireTestSupport
import XCTest

/// Mirrors Android's `ChatJourneyTest`; the case table is in docs/e2e/iE6-chat.md. Finds UI by identifier only.
/// A case that is not yet implemented skips on its first line; the story that satisfies it deletes that line.
@MainActor
final class ChatJourneyTests: XCTestCase {
    /// Always true. It keeps the body of a skipped case compiled without an unreachable-code error.
    private static let epicPending = true
    private static let timeout: TimeInterval = 15
    private static let question = "What is convolution?"

    private static let course = "sample-course-alpha"
    private static let thread = "a3c5d7e9-1b2d-4f60-9a8b-7c6d5e4f3a2b"
    private static let documentThread = "b4d6e8f0-2c3e-4a71-8b9c-6d5e4f3a2b1c"
    private static let lectureFile = "6f1c2a52-8b0e-4c6a-9d63-2a3a7c1d9e10"
    private static let citedPage = 4

    // MARK: Thread lists

    func testChatsTab_listsRecentThreads() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, _) = try await launchChat()
        openChatsTab(app)

        assertShown("thread-list", in: app)
        assertShown("screen-chats", in: app)
        assertShown("thread-row-\(Self.thread)", in: app)
    }

    func testCourseScreen_askEntryPoint_opensThatCoursesThreads() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try serveCourseBundle(on: server)
        openCourse(app)

        app.element("action-ask").tap()

        assertShown("thread-list", in: app)
        assertShown("thread-row-\(Self.thread)", in: app)
    }

    func testChatsTab_newThread_opensEmptyConversation() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        server.enqueue(
            "POST", "courses/\(Self.course)/threads",
            .json(try Fixtures.journey.data("chat-thread-created.json"), status: 201))
        server.serve("GET", "messages", with: try json("chat-messages-empty.json"))
        openChatsTab(app)
        assertShown("thread-list", in: app)

        app.element("action-new-thread").tap()

        assertShown("chat-input", in: app)
        assertShown("screen-conversation", in: app)
    }

    func testChatsTab_offline_showsCachedListWithBanner() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        openChatsTab(app)
        assertShown("thread-list", in: app)

        await server.stop()
        app.terminate()
        app.launch()
        openChatsTab(app)

        assertShown("chat-offline-banner", in: app)
        assertShown("thread-row-\(Self.thread)", in: app)
    }

    // MARK: Conversation

    func testConversation_send_showsUserBubble_thenStreamsAnswerIncrementally() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try openThreadReadyToSend(app, server, stream: "chat-stream-normal.ndjson")

        send(Self.question, in: app)

        assertShown("message-user-0", in: app)
        assertShown("answer-markdown", in: app)
        assertShown("message-assistant-1", in: app)
    }

    func testConversation_stopGeneration_keepsPartialAnswer() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        // Slower than the other streams, so Stop can be tapped while the answer is still arriving.
        try openThreadReadyToSend(
            app, server, stream: "chat-stream-normal.ndjson",
            pacing: FixtureResponse.Pacing(bytesPerChunk: 8, interval: .milliseconds(150)))
        send(Self.question, in: app)

        assertShown("message-assistant-1", in: app, timeout: 30)
        assertShown("action-stop", in: app)
        app.element("action-stop").tap()

        // Stop must go away, so a Stop that does nothing cannot pass.
        XCTAssertTrue(app.element("action-stop").waitForNonExistence(timeout: Self.timeout))
        assertShown("message-assistant-1", in: app)
    }

    func testConversation_rendersMarkdownAndMath() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try openThreadReadyToSend(app, server, stream: "chat-stream-markdown.ndjson")

        send("Explain convolution with the formula", in: app)

        assertShown("answer-markdown", in: app, timeout: 30)
        assertShown("answer-math", in: app)
    }

    // MARK: Citations

    func testAnswer_citationChip_opensViewerAtCitedPage() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try openThreadReadyToSend(app, server, stream: "chat-stream-normal.ndjson")
        send(Self.question, in: app)
        assertShown("answer-markdown", in: app)
        try serveDeck(on: server)

        assertShown("citation-chip-1", in: app)
        app.element("citation-chip-1").tap()

        assertShown("pdf-page-\(Self.citedPage)", in: app)
        assertShown("screen-pdf-viewer", in: app)
        XCTAssertTrue(app.element("pdf-page-\(Self.citedPage)").isHittable)
    }

    func testAnswer_sourcesRow_listsCitedSource() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try openThreadReadyToSend(app, server, stream: "chat-stream-normal.ndjson")

        send(Self.question, in: app)

        assertShown("answer-markdown", in: app)
        assertShown("sources-row", in: app)
        assertShown("source-row-1", in: app)
    }

    // MARK: Failures, retry, offline

    func testStream_errorMidStream_keepsPartial_showsRetry_retrySucceeds() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try openThreadReadyToSend(app, server, stream: "chat-stream-error-midstream.ndjson")
        send(Self.question, in: app)

        assertShown("chat-error", in: app)
        assertShown("message-assistant-1", in: app)
        assertShown("action-retry", in: app)

        try enqueueStream("chat-stream-normal.ndjson", on: server)
        app.element("action-retry").tap()
        assertShown("answer-markdown", in: app)

        // The retry re-sends the same question with the same key, so the server never stores it twice.
        let posts = try await messagePosts(server, count: 2)
        let key = try XCTUnwrap(posts.first?.header("Idempotency-Key"))
        XCTAssertNotNil(UUID(uuidString: key))
        XCTAssertEqual(posts.last?.header("Idempotency-Key"), key)
        XCTAssertEqual(try object(posts.first), try object(posts.last))
    }

    func testStream_inFlight429_backsOffWithSameKey_thenStreams() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        server.enqueue("POST", "messages", .json(try Fixtures.journey.data("error-busy.json"), status: 429))
        try openThreadReadyToSend(app, server, stream: "chat-stream-normal.ndjson")

        send(Self.question, in: app)

        // The busy answer is retried while the spinner stays up; no error is shown.
        assertShown("action-stop", in: app)
        assertShown("answer-markdown", in: app, timeout: 30)
        XCTAssertFalse(app.element("chat-error").exists)
        let posts = try await messagePosts(server, count: 2)
        let key = try XCTUnwrap(posts.first?.header("Idempotency-Key"))
        XCTAssertFalse(key.isEmpty)
        XCTAssertEqual(posts.last?.header("Idempotency-Key"), key)
    }

    func testStream_retryAfterDrop_replayedAnswer_settles_noDuplicateUserBubble() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try openThreadReadyToSend(app, server, stream: "chat-stream-error-midstream.ndjson")
        send(Self.question, in: app)
        assertShown("chat-error", in: app)

        // The answer finished while the connection was down: Retry gets the stored [user, done] replay.
        try enqueueStream("chat-stream-replay.ndjson", on: server)
        app.element("action-retry").tap()

        assertShown("answer-markdown", in: app)
        assertShown("message-user-0", in: app)
        XCTAssertFalse(app.element("message-user-2").exists)
        XCTAssertFalse(app.element("chat-error").exists)
    }

    func testStream_budgetReached_showsError_withoutRetry() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try openThreadReadyToSend(app, server, stream: "chat-stream-error-budget.ndjson")

        send("Summarise the whole course", in: app)

        assertShown("chat-error", in: app)
        XCTAssertFalse(app.element("action-retry").exists)
    }

    func testPreStream_aiUnavailable_showsError() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        server.enqueue("POST", "messages", .json(try Fixtures.journey.data("error-ai-unavailable.json"), status: 503))
        try openThread(app, server, history: "chat-messages-empty.json")

        send(Self.question, in: app)

        assertShown("chat-error", in: app)
        XCTAssertFalse(app.element("action-retry").exists)
    }

    func testHistory_failedAnswer_showsError_retrySucceeds() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        server.serve("GET", "messages", with: try json("chat-messages-history-failed.json"))
        openChatsTab(app)
        openThreadRow(app)

        assertShown("message-error-1", in: app)
        assertShown("action-retry", in: app)
        try enqueueStream("chat-stream-normal.ndjson", on: server)
        app.element("action-retry").tap()
        assertShown("answer-markdown", in: app)

        // No key survives a reload, so the app asks the server to retry the thread's last question.
        let post = try await messagePosts(server, count: 1).first
        XCTAssertEqual(try object(post), ["retry": true] as NSDictionary)
        XCTAssertNil(post?.header("Idempotency-Key"))
    }

    func testConversation_offline_disablesComposer_showsBanner() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try openThread(app, server, history: "chat-messages-history.json")
        assertShown("message-assistant-1", in: app)

        await server.stop()
        send(Self.question, in: app)

        assertShown("chat-offline-banner", in: app)
    }

    // MARK: Ask about this document

    func testViewer_askAboutDocument_opensDocumentScopedChat() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, server) = try await launchChat()
        try serveCourseBundle(on: server)
        try serveDeck(on: server)
        openCourse(app)
        app.element("tab-files").tap()
        assertShown("file-row-\(Self.lectureFile)", in: app)
        app.element("file-row-\(Self.lectureFile)").tap()
        assertShown("pdf-page-1", in: app)

        // Get-or-create, so asking again about the same file does not create a second thread.
        server.serve(
            "POST", "courses/\(Self.course)/files/\(Self.lectureFile)/thread",
            with: try json("chat-file-thread.json"))
        server.serve("GET", "messages", with: try json("chat-messages-history.json"))
        app.element("action-ask-about-doc").tap()

        assertShown("conversation-doc-header", in: app)
        assertShown("screen-conversation", in: app)
    }

    func testThreadList_documentThread_carriesDocumentBadge() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE6") }
        let (app, _) = try await launchChat()
        openChatsTab(app)
        assertShown("thread-list", in: app)

        assertShown("thread-row-\(Self.documentThread)", in: app)
        assertShown("thread-doc-badge", in: app)
    }
}

// MARK: - Helpers

extension ChatJourneyTests {
    /// A paired install on the fixture server, serving the course list and both thread lists.
    private func launchChat() async throws -> (XCUIApplication, FixtureServer) {
        let server = try await startFixtureServer()
        let routes = [
            ("me", "me.json"),
            ("courses", "courses-list.json"),
            ("threads", "chat-threads-recent.json"),
            ("courses/\(Self.course)/threads", "chat-threads-course.json"),
        ]
        for (path, fixture) in routes {
            server.serve("GET", path, with: try json(fixture))
        }
        return (XCUIApplication.launchQuire(for: self, server: server, token: "test-token"), server)
    }

    private func json(_ fixture: String) throws -> FixtureResponse {
        .json(try Fixtures.journey.data(fixture))
    }

    private func serveCourseBundle(on server: FixtureServer) throws {
        let routes = [
            ("", "course-detail.json"),
            ("/sessions", "course-sessions.json"),
            ("/files", "course-files.json"),
            ("/notes", "course-notes.json"),
        ]
        for (suffix, fixture) in routes {
            server.serve("GET", "courses/\(Self.course)\(suffix)", with: try json(fixture))
        }
    }

    private func serveDeck(on server: FixtureServer) throws {
        let deck = try Fixtures.journey.data("lecture-1.pdf")
        server.serve("GET", "content", with: .file(deck, contentType: "application/pdf", etag: "\"pdf-v1\""))
    }

    private func enqueueStream(
        _ fixture: String,
        on server: FixtureServer,
        pacing: FixtureResponse.Pacing = FixtureResponse.Pacing()
    ) throws {
        server.enqueue("POST", "messages", .ndjson(try Fixtures.journey.data(fixture), pacing: pacing))
    }

    private func openChatsTab(_ app: XCUIApplication) {
        XCTAssertTrue(app.tab("nav-chats").waitForExistence(timeout: Self.timeout))
        app.tab("nav-chats").tap()
    }

    private func openCourse(_ app: XCUIApplication) {
        let card = app.element("course-card-\(Self.course)")
        XCTAssertTrue(card.waitForExistence(timeout: Self.timeout))
        card.tap()
        assertShown("screen-course", in: app)
    }

    private func openThreadRow(_ app: XCUIApplication) {
        assertShown("thread-row-\(Self.thread)", in: app)
        app.element("thread-row-\(Self.thread)").tap()
    }

    private func openThread(_ app: XCUIApplication, _ server: FixtureServer, history: String) throws {
        server.serve("GET", "messages", with: try json(history))
        openChatsTab(app)
        openThreadRow(app)
        assertShown("chat-input", in: app)
    }

    /// An existing thread with an empty history and one streamed answer queued, ready to send.
    private func openThreadReadyToSend(
        _ app: XCUIApplication,
        _ server: FixtureServer,
        stream: String,
        pacing: FixtureResponse.Pacing = FixtureResponse.Pacing()
    ) throws {
        try enqueueStream(stream, on: server, pacing: pacing)
        try openThread(app, server, history: "chat-messages-empty.json")
    }

    private func send(_ text: String, in app: XCUIApplication) {
        let input = app.element("chat-input")
        XCTAssertTrue(input.waitForExistence(timeout: Self.timeout))
        input.tap()
        input.typeText(text)
        let button = app.element("action-send")
        XCTAssertTrue(button.wait(for: \.isEnabled, toEqual: true, timeout: Self.timeout))
        button.tap()
    }

    /// The first `count` questions posted, waiting for them to arrive.
    private func messagePosts(_ server: FixtureServer, count: Int) async throws -> [RecordedRequest] {
        let clock = ContinuousClock()
        let deadline = clock.now + .seconds(Self.timeout)
        var posts: [RecordedRequest] = []
        repeat {
            posts = server.requests.filter { $0.method == "POST" && $0.path.hasSuffix("/messages") }
            if posts.count >= count { break }
            try await Task.sleep(for: .milliseconds(100))
        } while clock.now < deadline
        XCTAssertGreaterThanOrEqual(posts.count, count, "Expected \(count) posted question(s)")
        return Array(posts.prefix(count))
    }

    /// The request body as JSON, so key order does not matter.
    private func object(_ request: RecordedRequest?) throws -> NSDictionary {
        let body = try XCTUnwrap(request).body
        return try XCTUnwrap(try JSONSerialization.jsonObject(with: body) as? NSDictionary)
    }

    private func assertShown(
        _ identifier: String,
        in app: XCUIApplication,
        timeout: TimeInterval = ChatJourneyTests.timeout,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(
            app.element(identifier).waitForExistence(timeout: timeout), "\(identifier) not shown", file: file,
            line: line)
    }
}
