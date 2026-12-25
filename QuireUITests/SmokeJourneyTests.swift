import XCTest

/// Mirrors Android's `MainActivitySmokeTest`: the app launches and shows its root.
@MainActor
final class SmokeJourneyTests: XCTestCase {
    func testLaunch_showsAppRoot() {
        let app = XCUIApplication.launchQuire(for: self)
        XCTAssertTrue(app.otherElements["app-root"].waitForExistence(timeout: 15))
    }

    /// RTL readiness: the shell lays out under the right-to-left pseudolanguage.
    func testLaunch_inRightToLeft_showsAppRoot() {
        let app = XCUIApplication.launchQuire(
            for: self,
            extraArguments: ["-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES"]
        )
        XCTAssertTrue(app.otherElements["app-root"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 5))
    }
}
