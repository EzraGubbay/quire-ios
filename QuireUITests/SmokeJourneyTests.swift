import QuireTestSupport
import XCTest

/// Mirrors Android's `MainActivitySmokeTest`: the app launches and shows its root, against the fixture server.
@MainActor
final class SmokeJourneyTests: XCTestCase {
    func testLaunch_showsAppRoot() async throws {
        let server = try await startFixtureServer()
        let app = XCUIApplication.launchQuire(for: self, server: server)
        XCTAssertTrue(app.otherElements["app-root"].waitForExistence(timeout: 15))
    }

    /// RTL readiness: the shell lays out under the right-to-left pseudolanguage.
    func testLaunch_inRightToLeft_showsAppRoot() async throws {
        let server = try await startFixtureServer()
        let app = XCUIApplication.launchQuire(
            for: self,
            server: server,
            extraArguments: ["-AppleTextDirection", "YES", "-NSForceRightToLeftWritingDirection", "YES"]
        )
        XCTAssertTrue(app.otherElements["app-root"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 5))
    }

    /// The journey fixtures ship in this bundle and the server, in this process, serves them.
    func testFixtureServer_servesTheJourneyFixtures() async throws {
        let server = try await startFixtureServer()
        for name in ["courses-list.json", "chat-stream-normal.ndjson", "lecture-1.pdf", "week1.md"] {
            XCTAssertFalse(try Fixtures.journey.data(name).isEmpty, name)
        }
        server.serve("GET", "me", with: .json(try Fixtures.journey.data("me.json")))

        let (data, _) = try await URLSession.shared.data(from: server.baseURL.appending(path: "api/mobile/v1/me"))

        XCTAssertEqual(data, try Fixtures.journey.data("me.json"))
    }
}
