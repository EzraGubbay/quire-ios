import XCTest

@testable import Quire

@MainActor
final class CompositionRootTests: XCTestCase {
    func testAppInfoComesFromTheBundle() {
        let info = CompositionRoot.appInfo(from: .main)
        XCTAssertEqual(info.version, Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)
        XCTAssertEqual(info.build, Bundle.main.infoDictionary?["CFBundleVersion"] as? String)
    }

    func testEnvironmentCarriesAppInfo() {
        let launch = LaunchConfiguration(arguments: [], environment: [:])
        XCTAssertEqual(CompositionRoot.makeEnvironment(launch: launch).appInfo, CompositionRoot.appInfo(from: .main))
    }
}
