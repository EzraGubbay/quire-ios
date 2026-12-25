import XCTest

/// Mirrors Android's `ShellJourneyTest` (cases listed in docs/e2e/iE2-shell.md). Finds UI by identifier only.
@MainActor
final class ShellJourneyTests: XCTestCase {
    func testLaunch_startsOnCoursesDestination() {
        let app = XCUIApplication.launchQuire(for: self)
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 15))
        XCTAssertTrue(app.tab("nav-courses").isSelected)
    }

    func testSwitchingTabs_showsEachTopLevelDestination() {
        let app = XCUIApplication.launchQuire(for: self)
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

    func testTopBarAction_opensSettings() {
        let app = XCUIApplication.launchQuire(for: self)
        XCTAssertTrue(app.element("action-settings").waitForExistence(timeout: 15))
        app.element("action-settings").tap()
        XCTAssertTrue(app.element("screen-settings").waitForExistence(timeout: 10))
    }

    /// iOS has no system back; the navigation bar's back button is the equivalent of Android's system back.
    func testBack_fromSettings_returnsToShell() {
        let app = XCUIApplication.launchQuire(for: self)
        XCTAssertTrue(app.element("action-settings").waitForExistence(timeout: 15))
        app.element("action-settings").tap()
        XCTAssertTrue(app.element("screen-settings").waitForExistence(timeout: 10))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 5))
    }
}
