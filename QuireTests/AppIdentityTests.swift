import XCTest

/// Host-app checks of what the built bundle declares. Identifiers cannot change after the first TestFlight build.
final class AppIdentityTests: XCTestCase {
    private var info: [String: Any] { Bundle.main.infoDictionary ?? [:] }

    func testBundleIdentifier() {
        XCTAssertEqual(Bundle.main.bundleIdentifier, "com.ezragubbay.quire")
    }

    func testMarketingVersionIsPlainSemver() throws {
        let version = try XCTUnwrap(info["CFBundleShortVersionString"] as? String)
        XCTAssertNotNil(version.wholeMatch(of: /\d+\.\d+\.\d+/), "not MAJOR.MINOR.PATCH: \(version)")
    }

    func testRegistersQuireURLScheme() throws {
        let types = try XCTUnwrap(info["CFBundleURLTypes"] as? [[String: Any]])
        let schemes = types.flatMap { $0["CFBundleURLSchemes"] as? [String] ?? [] }
        XCTAssertTrue(schemes.contains("quire"))
    }

    func testDeclaresNoNonExemptEncryption() {
        XCTAssertEqual(info["ITSAppUsesNonExemptEncryption"] as? Bool, false)
    }

    /// UI tests reach the fixture server over plain http on the loopback address. Release builds must not carry
    /// this exception.
    func testDebugBuildAllowsLocalNetworkingOnly() throws {
        #if DEBUG
            let security = try XCTUnwrap(info["NSAppTransportSecurity"] as? [String: Any])
            XCTAssertEqual(security["NSAllowsLocalNetworking"] as? Bool, true)
            XCTAssertEqual(security.count, 1)
        #else
            XCTAssertNil(info["NSAppTransportSecurity"])
        #endif
    }
}
