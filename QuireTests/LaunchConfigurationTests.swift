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

    private let container = URL(filePath: "/container", directoryHint: .isDirectory)

    func testNormalLaunch_storesInTheContainerItself() {
        let config = LaunchConfiguration(arguments: [], environment: ["QUIRE_TEST_NAMESPACE": "run1"])
        XCTAssertNil(config.testNamespace)
        XCTAssertEqual(config.storageDirectory(in: container), container)
    }

    func testUITestLaunch_storesUnderItsNamespace() {
        let config = LaunchConfiguration(arguments: ["-UITest"], environment: ["QUIRE_TEST_NAMESPACE": "Run-1"])
        XCTAssertEqual(config.testNamespace, "Run-1")
        XCTAssertEqual(config.storageDirectory(in: container).path(), "/container/uitest/Run-1/")
    }

    /// A UI test never reads or writes the real data, even when it names no usable namespace.
    func testUITestLaunch_withoutUsableNamespaceUsesTheDefaultOne() {
        for bad in [nil, "", "..", "a/b", "a b"] {
            let environment = bad.map { ["QUIRE_TEST_NAMESPACE": $0] } ?? [:]
            let config = LaunchConfiguration(arguments: ["-UITest"], environment: environment)
            XCTAssertEqual(config.testNamespace, "default", "accepted \(bad ?? "nil")")
        }
    }

    func testPrepareStorage_createsTheNamespaceAndRemovesEarlierRuns() throws {
        let files = FileManager.default
        let root = files.temporaryDirectory.appending(path: UUID().uuidString, directoryHint: .isDirectory)
        defer { try? files.removeItem(at: root) }
        let earlier = root.appending(path: "uitest/earlier", directoryHint: .isDirectory)
        let real = root.appending(path: "quire.sqlite")
        try files.createDirectory(at: earlier, withIntermediateDirectories: true)
        try Data("real".utf8).write(to: real)
        let config = LaunchConfiguration(arguments: ["-UITest"], environment: ["QUIRE_TEST_NAMESPACE": "now"])

        try config.prepareStorage(in: root)
        let kept = config.storageDirectory(in: root).appending(path: "kept")
        try Data().write(to: kept)
        try config.prepareStorage(in: root)  // a relaunch within the same test keeps its data

        XCTAssertTrue(files.fileExists(atPath: kept.path()))
        XCTAssertFalse(files.fileExists(atPath: earlier.path()))
        XCTAssertTrue(files.fileExists(atPath: real.path()))
    }

    func testPrepareStorage_doesNothingOnANormalLaunch() throws {
        let root = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try LaunchConfiguration(arguments: [], environment: [:]).prepareStorage(in: root)
        XCTAssertFalse(FileManager.default.fileExists(atPath: root.path()))
    }
}
