import QuireTestSupport
import XCTest

/// Mirrors Android's `ShellJourneyTest`; the case table is in docs/e2e/iE2-shell.md. Finds UI by identifier only.
/// A case that is not yet implemented skips on its first line; the story that satisfies it deletes that line.
@MainActor
final class ShellJourneyTests: XCTestCase {
    /// Always true. It keeps the body of a skipped case compiled without an unreachable-code error.
    private static let epicPending = true

    // MARK: Navigation

    func testLaunch_startsOnCoursesDestination() async throws {
        let app = try await launchShell()
        XCTAssertTrue(app.element("app-root").waitForExistence(timeout: 15))
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 5))
        XCTAssertTrue(app.tab("nav-courses").isSelected)
    }

    func testSwitchingTabs_showsEachTopLevelDestination() async throws {
        let app = try await launchShell()
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 15))
        let steps = [
            ("nav-downloads", "screen-downloads"), ("nav-chats", "screen-chats"), ("nav-courses", "screen-courses"),
        ]
        for (tabId, screenId) in steps {
            app.tab(tabId).tap()
            XCTAssertTrue(app.element(screenId).waitForExistence(timeout: 5), "\(screenId) not shown")
            XCTAssertTrue(app.tab(tabId).isSelected, "\(tabId) not selected")
        }
    }

    func testSwitchingTabsAndBack_keepsCoursesScrollState() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE2") }
        let app = try await launchShell()
        XCTAssertTrue(app.element("course-list").waitForExistence(timeout: 15))
        let card = app.element("course-card-sample-course-gamma")
        for _ in 0..<5 where !card.isHittable {
            app.element("course-list").swipeUp()
        }
        XCTAssertTrue(card.isHittable)

        app.tab("nav-downloads").tap()
        XCTAssertTrue(app.element("screen-downloads").waitForExistence(timeout: 5))
        app.tab("nav-courses").tap()

        // Still on screen without scrolling again.
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 5))
        XCTAssertTrue(card.isHittable)
    }

    func testTopBarAction_opensSettings() async throws {
        let app = try await launchShell()
        openSettings(app)
    }

    /// iOS has no system back; the navigation bar's back button is the equivalent.
    func testBack_fromSettings_returnsToShell() async throws {
        let app = try await launchShell()
        openSettings(app)
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 5))
    }

    // MARK: Theme

    func testSettings_exposesThemeOptions() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE2") }
        let app = try await launchShell()
        openSettings(app)
        for option in ["setting-theme-system", "setting-theme-light", "setting-theme-dark"] {
            XCTAssertTrue(app.element(option).waitForExistence(timeout: 5), "\(option) not shown")
        }
    }

    func testChangingTheme_selectsOptionImmediately() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE2") }
        let app = try await launchShell()
        openSettings(app)
        chooseDarkTheme(app)
    }

    func testThemeChoice_persistsAcrossRelaunch() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE2") }
        let app = try await launchShell()
        openSettings(app)
        chooseDarkTheme(app)

        app.terminate()
        app.launch()

        // Settings may or may not be restored after a relaunch.
        if !app.element("screen-settings").waitForExistence(timeout: 5) {
            openSettings(app)
        }
        XCTAssertTrue(app.element("setting-theme-dark").waitForExistence(timeout: 5))
        XCTAssertTrue(app.element("setting-theme-dark").isSelected)
    }

    // MARK: Helpers

    /// A paired install on the fixture server, which answers what the shell may fetch.
    private func launchShell() async throws -> XCUIApplication {
        let server = try await startFixtureServer()
        server.serve("GET", "me", with: .json(try Fixtures.journey.data("me.json")))
        server.serve("GET", "courses", with: .json(try Fixtures.journey.data("courses-list.json")))
        server.serve("GET", "threads", with: .json(try Fixtures.journey.data("chat-threads-recent.json")))
        return XCUIApplication.launchQuire(for: self, server: server, token: "test-token")
    }

    private func openSettings(_ app: XCUIApplication) {
        XCTAssertTrue(app.element("action-settings").waitForExistence(timeout: 15))
        app.element("action-settings").tap()
        XCTAssertTrue(app.element("screen-settings").waitForExistence(timeout: 10))
    }

    private func chooseDarkTheme(_ app: XCUIApplication) {
        let dark = app.element("setting-theme-dark")
        XCTAssertTrue(dark.waitForExistence(timeout: 5))
        dark.tap()
        XCTAssertTrue(dark.wait(for: \.isSelected, toEqual: true, timeout: 5))
    }
}
