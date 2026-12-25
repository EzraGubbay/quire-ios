import QuireTestSupport
import XCTest

/// Mirrors Android's `CoursesJourneyTest`; the case table is in docs/e2e/iE4-browse.md. Finds UI by identifier only.
/// A case that is not yet implemented skips on its first line; the story that satisfies it deletes that line.
@MainActor
final class CoursesJourneyTests: XCTestCase {
    /// Always true. It keeps the body of a skipped case compiled without an unreachable-code error.
    private static let epicPending = true
    private static let timeout: TimeInterval = 10

    private static let course = "sample-course-alpha"
    private static let lectureFile = "6f1c2a52-8b0e-4c6a-9d63-2a3a7c1d9e10"
    private static let recitationFile = "7a2d3b63-9c1f-4d7b-ae74-3b4b8d2eaf21"
    private static let lectureNote = "0d6f6c3e-4f5a-4b0b-8f0e-9a6b1d2c3e4f"

    // MARK: Courses list

    func testSignedInLaunch_showsSemesterGroupedCourseList() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, _) = try await launchPaired()

        for identifier in ["screen-courses", "course-list", "course-group-winter-2026", "course-group-spring-2026"] {
            assertShown(identifier, in: app)
        }
        assertShown("course-card-sample-course-alpha", in: app)
        assertShown("course-card-sample-course-beta", in: app)
        let last = app.element("course-card-sample-course-gamma")
        for _ in 0..<5 where !last.isHittable {
            app.element("course-list").swipeUp()
        }
        XCTAssertTrue(last.isHittable)
    }

    func testCoursesList_pullToRefresh_refetchesFromServer() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, server) = try await launchPaired()
        assertShown("course-list", in: app)
        try await server.waitForRequest("GET", "courses", timeout: .seconds(Self.timeout))
        // While the launch refresh is in flight a pull is ignored.
        XCTAssertTrue(app.element("courses-refreshing").waitForNonExistence(timeout: Self.timeout))
        let before = courseRequests(server)

        // A slow drag, not a fling, so the pull passes the refresh threshold. Retried, as a synthetic pull can drop.
        let list = app.element("course-list")
        for _ in 0..<3 where courseRequests(server) == before {
            let start = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.1))
            let end = list.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.9))
            start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.25)
            try await waitUntil(timeout: .seconds(4)) { self.courseRequests(server) > before }
        }

        XCTAssertGreaterThan(courseRequests(server), before, "Pull-to-refresh never issued a second GET /courses")
        assertShown("course-list", in: app)
    }

    func testRelaunchWithServerDown_showsCachedCourses_withOfflineBanner() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, server) = try await launchPaired()
        assertShown("course-card-sample-course-alpha", in: app)

        await server.stop()
        app.terminate()
        app.launch()

        for identifier in [
            "offline-banner", "screen-courses", "course-list", "course-card-sample-course-alpha",
        ] {
            assertShown(identifier, in: app, timeout: 15)
        }
    }

    // MARK: Course screen tabs

    func testTapCourseCard_opensCourse_onSessionsTab_showsLectureOneWithDeck() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, _) = try await launchPaired()
        openCourse(app)

        assertShown("screen-course", in: app)
        assertShown("course-tabs", in: app)
        XCTAssertTrue(app.element("tab-sessions").isSelected)
        assertShown("session-row-lecture-1", in: app)
        assertShown("session-deck-\(Self.lectureFile)", in: app)
    }

    func testCourseScreen_exposesSessionsFilesNotesTabs() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, _) = try await launchPaired()
        openCourse(app)

        for identifier in ["tab-sessions", "tab-files", "tab-notes"] {
            assertShown(identifier, in: app)
        }
        app.element("tab-files").tap()
        assertShown("file-list", in: app)
        app.element("tab-notes").tap()
        assertShown("note-list", in: app)
    }

    func testCourseScreen_notesTab_listsCachedNotes() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, _) = try await launchPaired()
        openCourse(app)

        app.element("tab-notes").tap()
        assertShown("note-list", in: app)
        assertShown("note-row-\(Self.lectureNote)", in: app)
    }

    // MARK: Files tab

    func testFilesTab_recitationFilterChip_narrowsList() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, _) = try await launchPaired()
        openCourse(app)
        app.element("tab-files").tap()
        assertShown("file-row-\(Self.lectureFile)", in: app)
        assertShown("file-row-\(Self.recitationFile)", in: app)

        app.element("filter-chip-recitation").tap()

        assertShown("file-row-\(Self.recitationFile)", in: app)
        XCTAssertTrue(app.element("file-row-\(Self.lectureFile)").waitForNonExistence(timeout: 5))
    }

    func testFilesTab_showsTypeChipsAndSortControl() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, _) = try await launchPaired()
        openCourse(app)
        app.element("tab-files").tap()
        assertShown("file-row-\(Self.lectureFile)", in: app)

        assertShown("file-type-chip", in: app)
        assertShown("sort-control", in: app)
    }

    func testFilesTab_openFileInfoSheet_showsFormatsAndSize() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, _) = try await launchPaired()
        openCourse(app)
        app.element("tab-files").tap()

        assertShown("file-row-\(Self.lectureFile)", in: app)
        app.element("file-row-\(Self.lectureFile)").press(forDuration: 1)

        assertShown("file-info-sheet", in: app)
    }

    // MARK: Search

    func testSearch_fromCourses_findsFileByTitle() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE4") }
        let (app, server) = try await launchPaired()
        openCourse(app)
        // Search reads the local store, so wait until the course bundle has been fetched before leaving.
        try await server.waitForRequest("GET", "courses/\(Self.course)/notes", timeout: .seconds(Self.timeout))
        app.navigationBars.buttons.element(boundBy: 0).tap()

        assertShown("action-search", in: app)
        app.element("action-search").tap()
        assertShown("screen-search", in: app)
        let field = app.element("search-field")
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Convolution")

        assertShown("search-result-file-\(Self.lectureFile)", in: app)
        assertShown("search-section-files", in: app)
    }

    // MARK: Helpers

    /// A paired install on the fixture server, serving the course list and one course's bundle.
    private func launchPaired() async throws -> (XCUIApplication, FixtureServer) {
        let server = try await startFixtureServer()
        let routes = [
            ("me", "me.json"),
            ("courses", "courses-list.json"),
            ("courses/\(Self.course)", "course-detail.json"),
            ("courses/\(Self.course)/sessions", "course-sessions.json"),
            ("courses/\(Self.course)/files", "course-files.json"),
            ("courses/\(Self.course)/notes", "course-notes.json"),
        ]
        for (path, fixture) in routes {
            server.serve("GET", path, with: .json(try Fixtures.journey.data(fixture)))
        }
        return (XCUIApplication.launchQuire(for: self, server: server, token: "test-token"), server)
    }

    private func openCourse(_ app: XCUIApplication) {
        let card = app.element("course-card-\(Self.course)")
        XCTAssertTrue(card.waitForExistence(timeout: 15))
        card.tap()
        assertShown("screen-course", in: app)
    }

    private func assertShown(
        _ identifier: String,
        in app: XCUIApplication,
        timeout: TimeInterval = CoursesJourneyTests.timeout,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        XCTAssertTrue(
            app.element(identifier).waitForExistence(timeout: timeout), "\(identifier) not shown", file: file,
            line: line)
    }

    private func courseRequests(_ server: FixtureServer) -> Int {
        server.requests.filter { $0.method == "GET" && $0.path.hasSuffix("/courses") }.count
    }

    /// Polls until `condition` holds or `timeout` passes; the caller asserts.
    private func waitUntil(timeout: Duration, _ condition: () -> Bool) async throws {
        let clock = ContinuousClock()
        let deadline = clock.now + timeout
        while !condition(), clock.now < deadline {
            try await Task.sleep(for: .milliseconds(100))
        }
    }
}
