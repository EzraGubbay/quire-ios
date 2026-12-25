import QuireTestSupport
import XCTest

/// Mirrors Android's `AuthJourneyTest`; the case table is in docs/e2e/iE3-auth.md. Finds UI by identifier only.
/// Every case starts from a fresh install. A case that is not yet implemented skips on its first line; the story
/// that satisfies it deletes that line.
@MainActor
final class AuthJourneyTests: XCTestCase {
    /// Always true. It keeps the body of a skipped case compiled without an unreachable-code error.
    private static let epicPending = true
    private static let pairTimeout: TimeInterval = 10

    // MARK: Pairing screen

    func testFreshInstall_showsPairScreen_notTabShell() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE3") }
        let server = try await startFixtureServer()
        let app = XCUIApplication.launchQuire(for: self, server: server)

        XCTAssertTrue(app.element("screen-pair").waitForExistence(timeout: 15))
        for identifier in ["field-server-url", "field-pair-code", "field-device-name", "action-pair"] {
            XCTAssertTrue(app.element(identifier).exists, "\(identifier) not shown")
        }
        XCTAssertFalse(app.element("app-root").exists)
    }

    func testEnterServerUrlAndCode_pairs_landsOnCourses() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE3") }
        let server = try await startPairingServer()
        let app = XCUIApplication.launchQuire(for: self, server: server)
        pair(app, with: server)

        XCTAssertTrue(app.element("app-root").waitForExistence(timeout: Self.pairTimeout))
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 5))
        try await server.waitForRequest("POST", "auth/pair", timeout: .seconds(5))
    }

    func testRelaunch_afterPairing_staysSignedIn() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE3") }
        let server = try await startPairingServer()
        let app = XCUIApplication.launchQuire(for: self, server: server)
        pair(app, with: server)
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: Self.pairTimeout))

        relaunch(app)

        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: 15))
        XCTAssertFalse(app.element("screen-pair").exists)
    }

    func testInvalidOrExpiredCode_showsError_staysOnPair() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE3") }
        let server = try await startFixtureServer()
        let error = try Fixtures.journey.data("error-invalid-code.json")
        server.serve("POST", "auth/pair", with: .json(error, status: 400))
        let app = XCUIApplication.launchQuire(for: self, server: server)
        pair(app, with: server)

        XCTAssertTrue(app.element("pair-error").waitForExistence(timeout: Self.pairTimeout))
        XCTAssertTrue(app.element("screen-pair").exists)
        XCTAssertFalse(app.element("app-root").exists)
    }

    // MARK: QR and deep link

    func testQuirePairDeepLink_prefillsServerAndCode() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE3") }
        let server = try await startFixtureServer()
        let app = XCUIApplication.launchQuire(for: self, server: server)
        let link = "quire://pair?server=https%3A%2F%2Fquire.example.com&code=AbC12345"
        app.open(try XCTUnwrap(URL(string: link)))

        XCTAssertTrue(app.element("screen-pair").waitForExistence(timeout: 15))
        XCTAssertTrue(text(of: app.element("field-server-url")).contains("https://quire.example.com"))
        XCTAssertTrue(text(of: app.element("field-pair-code")).localizedCaseInsensitiveContains("AbC12345"))
        XCTAssertTrue(app.element("action-scan-qr").exists)
    }

    // MARK: Session lifecycle

    func testSignOut_fromSettings_returnsToPair_andClearsToken() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE3") }
        let server = try await startPairingServer()
        server.serve("DELETE", "auth/token", with: FixtureResponse(status: 204))
        let app = XCUIApplication.launchQuire(for: self, server: server)
        pair(app, with: server)
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: Self.pairTimeout))

        app.element("action-settings").tap()
        XCTAssertTrue(app.element("settings-account").waitForExistence(timeout: 10))
        let signOut = app.element("action-sign-out")
        for _ in 0..<5 where !signOut.isHittable {
            app.element("screen-settings").swipeUp()
        }
        signOut.tap()

        XCTAssertTrue(app.element("screen-pair").waitForExistence(timeout: Self.pairTimeout))
        try await server.waitForRequest("DELETE", "auth/token", timeout: .seconds(5))

        // The token is gone, so a relaunch stays on Pair.
        relaunch(app)
        XCTAssertTrue(app.element("screen-pair").waitForExistence(timeout: 15))
        XCTAssertFalse(app.element("screen-courses").exists)
    }

    func testExpiredSession_onRelaunch_returnsToPairWithMessage() async throws {
        if Self.epicPending { throw XCTSkip("QMOB-iE3") }
        let server = try await startPairingServer()
        let app = XCUIApplication.launchQuire(for: self, server: server)
        pair(app, with: server)
        XCTAssertTrue(app.element("screen-courses").waitForExistence(timeout: Self.pairTimeout))

        // The token is revoked server-side: the next authenticated call answers 401.
        let unauthorized = try Fixtures.journey.data("error-unauthorized.json")
        server.serve("GET", "me", with: .json(unauthorized, status: 401))
        server.serve("GET", "courses", with: .json(unauthorized, status: 401))
        relaunch(app)

        XCTAssertTrue(app.element("pair-error").waitForExistence(timeout: 15))
        XCTAssertTrue(app.element("screen-pair").exists)
    }

    // MARK: Helpers

    /// A server that accepts a pairing and answers what the app fetches once signed in.
    private func startPairingServer() async throws -> FixtureServer {
        let server = try await startFixtureServer()
        server.serve("POST", "auth/pair", with: .json(try Fixtures.journey.data("pair-success.json")))
        server.serve("GET", "me", with: .json(try Fixtures.journey.data("me.json")))
        server.serve("GET", "courses", with: .json(try Fixtures.journey.data("courses-list.json")))
        return server
    }

    /// Fills the Pair form and submits it. The device name keeps its prefill.
    private func pair(_ app: XCUIApplication, with server: FixtureServer) {
        XCTAssertTrue(app.element("screen-pair").waitForExistence(timeout: 15))
        replaceText(in: app.element("field-server-url"), with: server.baseURL.absoluteString)
        replaceText(in: app.element("field-pair-code"), with: "AbC12345")

        let button = app.element("action-pair")
        XCTAssertTrue(button.wait(for: \.isEnabled, toEqual: true, timeout: Self.pairTimeout))
        // The keyboard may cover the button.
        for _ in 0..<3 where !button.isHittable {
            app.element("screen-pair").swipeUp()
        }
        button.tap()
    }

    private func replaceText(in field: XCUIElement, with text: String) {
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        // Tap at the trailing end so the cursor lands after the current text. An empty field reports its
        // placeholder as the value, which only costs a few extra deletes.
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        let current = self.text(of: field)
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: current.count) + text)
    }

    private func text(of element: XCUIElement) -> String {
        element.value as? String ?? ""
    }

    private func relaunch(_ app: XCUIApplication) {
        app.terminate()
        app.launch()
    }
}
