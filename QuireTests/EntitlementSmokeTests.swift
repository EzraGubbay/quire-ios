import QuireCore
import Security
import XCTest

/// Proves the entitlements are live in the built app (Quire/Quire.entitlements), on an unsigned-team Simulator
/// build signed ad-hoc. If these fail, App Group storage and the shared Keychain token cannot work either.
final class EntitlementSmokeTests: XCTestCase {
    private let service = "app.quire.entitlement-smoke"

    override func tearDown() {
        SecItemDelete([kSecClass: kSecClassGenericPassword, kSecAttrService: service] as CFDictionary)
        super.tearDown()
    }

    func testAppGroupContainerIsAvailable() {
        let url = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppIdentifiers.appGroup)
        XCTAssertNotNil(url, "App Group \(AppIdentifiers.appGroup) has no container: entitlement missing")
    }

    func testKeychainItemRoundTripsWithTheSharedAccessGroup() throws {
        let group = try sharedAccessGroup()
        XCTAssertTrue(group.hasSuffix(AppIdentifiers.keychainAccessGroupSuffix), "unexpected access group \(group)")

        let add: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: "explicit-group",
            kSecAttrAccessGroup: group,
            kSecAttrAccessible: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            kSecValueData: Data("secret".utf8),
        ]
        XCTAssertEqual(SecItemAdd(add as CFDictionary, nil), errSecSuccess)

        var result: CFTypeRef?
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: "explicit-group",
            kSecAttrAccessGroup: group,
            kSecReturnData: true,
        ]
        XCTAssertEqual(SecItemCopyMatching(query as CFDictionary, &result), errSecSuccess)
        XCTAssertEqual(result as? Data, Data("secret".utf8))
    }

    /// The default access group the app writes to: the first `keychain-access-groups` entry with the team prefix
    /// expanded (empty without a team). Discovered by writing an item without a group and reading it back.
    private func sharedAccessGroup() throws -> String {
        let add: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: "probe",
            kSecValueData: Data("probe".utf8),
            kSecReturnAttributes: true,
        ]
        var attributes: CFTypeRef?
        let status = SecItemAdd(add as CFDictionary, &attributes)
        XCTAssertEqual(status, errSecSuccess, "SecItemAdd failed: \(status)")
        let dict = try XCTUnwrap(attributes as? [CFString: Any])
        return try XCTUnwrap(dict[kSecAttrAccessGroup] as? String)
    }
}
