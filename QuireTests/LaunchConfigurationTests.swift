import XCTest

@testable import Quire

final class LaunchConfigurationTests: XCTestCase {
    func testNormalLaunch_ignoresTestOverrides() {
        let config = LaunchConfiguration(
            arguments: ["Quire"],
            environment: ["QUIRE_TEST_BASE_URL": "http://127.0.0.1:8080", "QUIRE_TEST_TOKEN": "t"]
        )
        XCTAssertFalse(config.isUITest)
        XCTAssertNil(config.testBaseURL)
        XCTAssertNil(config.testToken)
    }

    func testUITestLaunch_readsBaseURLAndToken() {
        let config = LaunchConfiguration(
            arguments: ["Quire", "-UITest"],
            environment: ["QUIRE_TEST_BASE_URL": "http://127.0.0.1:8080", "QUIRE_TEST_TOKEN": "t"]
        )
        XCTAssertTrue(config.isUITest)
        XCTAssertEqual(config.testBaseURL, URL(string: "http://127.0.0.1:8080"))
        XCTAssertEqual(config.testToken, "t")
    }

    func testUITestLaunch_rejectsUnusableBaseURLs() {
        for bad in ["", "not a url", "ftp://127.0.0.1", "file:///tmp", "http://"] {
            let config = LaunchConfiguration(arguments: ["-UITest"], environment: ["QUIRE_TEST_BASE_URL": bad])
            XCTAssertNil(config.testBaseURL, "accepted \(bad)")
        }
    }

    func testUITestLaunch_emptyTokenIsNoToken() {
        let config = LaunchConfiguration(arguments: ["-UITest"], environment: ["QUIRE_TEST_TOKEN": ""])
        XCTAssertNil(config.testToken)
    }
}
