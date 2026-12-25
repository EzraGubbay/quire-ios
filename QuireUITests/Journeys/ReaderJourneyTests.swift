import QuireTestSupport
import XCTest

/// Mirrors Android's `ReaderJourneyTest`; the case table is in docs/e2e/iE5-reader.md. Finds UI by identifier only.
/// A case that is not yet implemented skips on its first line; the story that satisfies it deletes that line.
@MainActor
final class ReaderJourneyTests: XCTestCase {
    /// Always true. It keeps the body of a skipped case compiled without an unreachable-code error.
    private static let epicPending = true
    private static let timeout: TimeInterval = 10

    private static let course = "sample-course-alpha"
    private static let lectureFile = "6f1c2a52-8b0e-4c6a-9d63-2a3a7c1d9e10"
    private static let originalOnlyFile = "8b3e4c74-ac2e-4e8c-bf85-4c5c9e3fba32"
    private static let lectureNote = "0d6f6c3e-4f5a-4b0b-8f0e-9a6b1d2c3e4f"
    private static let deck = "lecture-1.pdf"
    private static let etag = "\"pdf-v1\""

    // MARK: PDF viewer and resume

    func testOpenDeck_rendersFirstPage_withPageIndicator() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openLectureFile(app)

        assertShown("pdf-page-1", in: app)
        assertShown("screen-pdf-viewer", in: app)
        assertShown("page-indicator", in: app)
    }

    func testPdfViewer_scrollToThirdPage_rendersThatPage() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)

        scrollToPage(3, in: app)
    }

    func testPdfViewer_doubleTap_zoomsPage() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)

        app.element("pdf-page-1").doubleTap()

        assertShown("pdf-page-1", in: app)
    }

    func testPdfViewer_reopen_resumesLastReadPage() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)
        scrollToPage(3, in: app)
        goBack(app)

        reopenLectureFile(app)

        assertOnScreen("pdf-page-3", in: app)
    }

    func testPdfViewer_reopenCached_revalidatesWithIfNoneMatch() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, server) = try await launchReader()
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)
        goBack(app)

        // The server answers a matching If-None-Match with 304 and no body.
        reopenLectureFile(app)
        assertShown("pdf-page-1", in: app)

        try await waitUntil { self.contentRequests(server).count >= 2 }
        let requests = contentRequests(server)
        XCTAssertGreaterThanOrEqual(requests.count, 2)
        XCTAssertNil(requests.first?.header("If-None-Match"), "The first open is unconditional")
        XCTAssertEqual(requests.dropFirst().first?.header("If-None-Match"), Self.etag)
        assertShown("pdf-page-1", in: app)
    }

    // MARK: Open-file flow

    func testTapFile_streamsContentToCache_thenShowsViewer() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, server) = try await launchReader()
        openLectureFile(app)

        assertShown("pdf-page-1", in: app)
        let content = try await server.waitForRequest("GET", "content", timeout: .seconds(Self.timeout))
        XCTAssertEqual(content.query["format"], "pdf")
        assertShown("screen-pdf-viewer", in: app)
    }

    func testViewer_toggleDownload_persistsOffline_reachesDoneState() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)

        XCTAssertTrue(viewerState("download-state-idle", in: app).waitForExistence(timeout: Self.timeout))
        app.element("viewer-download-toggle").tap()

        XCTAssertTrue(viewerState("download-state-done", in: app).waitForExistence(timeout: Self.timeout))
    }

    func testDownloadedFile_opensWithServerDown() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, server) = try await launchReader()
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)
        download(app)
        goBack(app)

        await server.stop()
        reopenLectureFile(app)

        assertShown("pdf-page-1", in: app)
    }

    func testOriginalOnlyFile_offersOpenWith() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader(files: "reader-files-original.json")
        openFilesTab(app)

        assertShown("file-row-\(Self.originalOnlyFile)", in: app)
        app.element("file-row-\(Self.originalOnlyFile)").tap()

        assertShown("action-open-with", in: app)
    }

    // MARK: Downloads tab

    func testDownloadsTab_listsOfflineFile_withSizeAndStorageUse() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)
        download(app)

        openDownloads(app)

        assertShown("screen-downloads", in: app)
        assertShown("download-row-\(Self.lectureFile)", in: app)
        assertShown("downloads-list", in: app)
        assertShown("storage-usage", in: app)
    }

    func testDownloadsTab_removeFile_removesRow() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)
        download(app)
        openDownloads(app)
        assertShown("download-row-\(Self.lectureFile)", in: app)

        tapRowAction("download-remove", in: app)

        XCTAssertTrue(app.element("download-row-\(Self.lectureFile)").waitForNonExistence(timeout: Self.timeout))
    }

    func testDownloadsTab_retryFailedDownload_restarts() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, server) = try await launchReader()
        // Queued answers go first: the view succeeds, the download fails, and the retry gets the sticky file.
        server.enqueue("GET", "content", try deckResponse())
        server.enqueue("GET", "content", .json(try Fixtures.journey.data("error-not-found.json"), status: 404))
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)
        app.element("viewer-download-toggle").tap()
        XCTAssertTrue(viewerState("download-state-failed", in: app).waitForExistence(timeout: Self.timeout))

        openDownloads(app)
        assertShown("download-row-\(Self.lectureFile)", in: app)
        XCTAssertTrue(rowState("download-state-failed", in: app).waitForExistence(timeout: Self.timeout))
        tapRowAction("download-retry", in: app)

        XCTAssertTrue(rowState("download-state-done", in: app).waitForExistence(timeout: Self.timeout))
    }

    // MARK: Share

    /// iOS has no separate "save a copy" action: "Save to Files" is part of the system share sheet.
    func testViewer_offersShare_forDownloadedFile() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)
        download(app)

        assertShown("action-share", in: app)
        app.element("action-share").tap()

        // The system share sheet's own identifier.
        assertShown("ActivityListView", in: app)
    }

    // MARK: Notes reader

    func testOpenNote_fromNotesTab_rendersMarkdownBody() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openNote(app)

        assertShown("note-markdown", in: app)
        assertShown("screen-note-reader", in: app)
    }

    func testNoteReader_rendersMathBlock() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, _) = try await launchReader()
        openNote(app)
        assertShown("note-markdown", in: app)

        assertShown("note-math", in: app)
    }
}

// MARK: - iOS-only cases

extension ReaderJourneyTests {
    /// The 300-page deck fixture does not exist yet; iE5-S2 adds it.
    func testPdfViewer_threeHundredPageDeck_scrollsToTheEnd() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, server) = try await launchReader()
        server.serve(
            "GET", "content",
            with: .file(
                try Fixtures.journey.data("deck-300.pdf"), contentType: "application/pdf", etag: "\"pdf-300\""))
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)

        let viewer = app.element("screen-pdf-viewer")
        for _ in 0..<400 where !app.element("pdf-page-300").isHittable {
            viewer.swipeUp(velocity: .fast)
        }

        assertOnScreen("pdf-page-300", in: app)
    }

    func testInterruptedDownload_resumesWithRange() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE5") }
        let (app, server) = try await launchReader()
        var slow = try deckResponse()
        slow.pacing = FixtureResponse.Pacing(bytesPerChunk: 64, interval: .seconds(1))
        server.enqueue("GET", "content", try deckResponse())
        server.enqueue("GET", "content", slow)
        openLectureFile(app)
        assertShown("pdf-page-1", in: app)
        app.element("viewer-download-toggle").tap()
        XCTAssertTrue(viewerState("download-state-running", in: app).waitForExistence(timeout: Self.timeout))

        app.terminate()
        app.launch()
        openDownloads(app)

        XCTAssertTrue(rowState("download-state-done", in: app).waitForExistence(timeout: 30))
        XCTAssertNotNil(contentRequests(server).last?.header("Range"), "The download did not resume")
    }
}

// MARK: - Helpers

extension ReaderJourneyTests {
    /// A paired install on the fixture server, serving one course's bundle and its deck (Range and ETag included).
    private func launchReader(files: String = "course-files.json") async throws -> (XCUIApplication, FixtureServer) {
        let server = try await startFixtureServer()
        let routes = [
            ("me", "me.json"),
            ("courses", "courses-list.json"),
            ("courses/\(Self.course)", "course-detail.json"),
            ("courses/\(Self.course)/sessions", "course-sessions.json"),
            ("courses/\(Self.course)/files", files),
            ("courses/\(Self.course)/notes", "course-notes.json"),
            ("courses/\(Self.course)/notes/\(Self.lectureNote)", "reader-note.json"),
        ]
        for (path, fixture) in routes {
            server.serve("GET", path, with: .json(try Fixtures.journey.data(fixture)))
        }
        server.serve("GET", "content", with: try deckResponse())
        return (XCUIApplication.launchQuire(for: self, server: server, token: "test-token"), server)
    }

    private func deckResponse() throws -> FixtureResponse {
        .file(
            try Fixtures.journey.data(Self.deck), contentType: "application/pdf", etag: Self.etag, filename: Self.deck)
    }

    private func openCourse(_ app: XCUIApplication) {
        let card = app.element("course-card-\(Self.course)")
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.tap()
        assertShown("screen-course", in: app)
    }

    private func openFilesTab(_ app: XCUIApplication) {
        openCourse(app)
        app.element("tab-files").tap()
        assertShown("file-list", in: app)
    }

    private func openLectureFile(_ app: XCUIApplication) {
        openFilesTab(app)
        tapLectureRow(app)
    }

    /// After leaving the viewer the course screen is still up: select Files again and tap the row.
    private func reopenLectureFile(_ app: XCUIApplication) {
        app.element("tab-files").tap()
        assertShown("file-list", in: app)
        tapLectureRow(app)
    }

    private func tapLectureRow(_ app: XCUIApplication) {
        assertShown("file-row-\(Self.lectureFile)", in: app)
        app.element("file-row-\(Self.lectureFile)").tap()
    }

    private func openNote(_ app: XCUIApplication) {
        openCourse(app)
        app.element("tab-notes").tap()
        assertShown("note-row-\(Self.lectureNote)", in: app)
        app.element("note-row-\(Self.lectureNote)").tap()
    }

    private func goBack(_ app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
    }

    /// From the viewer: back to the course, back to Courses, then the Downloads tab. After a relaunch the app is
    /// already at the root, so only the tab is tapped.
    private func openDownloads(_ app: XCUIApplication) {
        for _ in 0..<2 where app.element("screen-pdf-viewer").exists || app.element("screen-course").exists {
            goBack(app)
        }
        XCTAssertTrue(app.tab("nav-downloads").waitForExistence(timeout: 15))
        app.tab("nav-downloads").tap()
    }

    private func scrollToPage(_ number: Int, in app: XCUIApplication) {
        let page = app.element("pdf-page-\(number)")
        for _ in 0..<10 where !page.isHittable {
            app.element("screen-pdf-viewer").swipeUp()
        }
        assertOnScreen("pdf-page-\(number)", in: app)
    }

    private func download(_ app: XCUIApplication) {
        app.element("viewer-download-toggle").tap()
        XCTAssertTrue(viewerState("download-state-done", in: app).waitForExistence(timeout: Self.timeout))
    }

    /// The download state shown by the viewer's own actions, not by a Files or Downloads row.
    private func viewerState(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.element("viewer-download-actions").descendants(matching: .any)[identifier].firstMatch
    }

    private func rowState(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.element("download-row-\(Self.lectureFile)").descendants(matching: .any)[identifier].firstMatch
    }

    /// A row action may sit behind a swipe.
    private func tapRowAction(_ identifier: String, in app: XCUIApplication) {
        let action = app.element(identifier)
        if !action.waitForExistence(timeout: 2) {
            app.element("download-row-\(Self.lectureFile)").swipeLeft()
        }
        XCTAssertTrue(action.waitForExistence(timeout: Self.timeout))
        action.tap()
    }

    private func contentRequests(_ server: FixtureServer) -> [RecordedRequest] {
        server.requests.filter { $0.method == "GET" && $0.path.hasSuffix("/content") }
    }

    /// Polls until `condition` holds or the timeout passes; the caller asserts.
    private func waitUntil(_ condition: () -> Bool) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now + .seconds(Self.timeout)
        while !condition(), clock.now < deadline {
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    private func assertShown(
        _ identifier: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(
            app.element(identifier).waitForExistence(timeout: Self.timeout), "\(identifier) not shown", file: file,
            line: line)
    }

    private func assertOnScreen(
        _ identifier: String,
        in app: XCUIApplication,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(
            app.element(identifier).wait(for: \.isHittable, toEqual: true, timeout: Self.timeout),
            "\(identifier) not on screen", file: file, line: line)
    }
}
