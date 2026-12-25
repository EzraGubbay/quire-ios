import Foundation

/// The vendored mobile contract (`Sources/QuireAPI/Contract`, byte-identical copies from quire) for tests.
/// It is bundled into QuireTestSupport through a symlink so Simulator tests can read it (the Simulator may not read
/// source folders the host protects). Some SwiftPM versions copy the symlink itself, which dangles inside the
/// bundle; then the source folder is used, which macOS `swift test` can always read. Never part of the app.
public enum ContractFixtures {
    /// The `Contract` directory: the bundled copy when it is complete, otherwise the source folder.
    public static let contractDirectory: URL = {
        if let bundled = Bundle.module.url(forResource: "Contract", withExtension: nil),
            FileManager.default.isReadableFile(atPath: bundled.appendingPathComponent("CONTRACT_SHA").path)
        {
            return bundled
        }
        return URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent()  // QuireTestSupport
            .deletingLastPathComponent()  // Sources
            .appendingPathComponent("QuireAPI/Contract", isDirectory: true)
    }()

    /// quire's `docs/api/fixtures/mobile-v1/`.
    public static var fixturesDirectory: URL {
        contractDirectory.appendingPathComponent("mobile-v1", isDirectory: true)
    }

    /// The vendored `mobile-v1.openapi.yaml`.
    public static var openAPISpec: URL {
        contractDirectory.appendingPathComponent("mobile-v1.openapi.yaml")
    }

    /// Raw bytes of one fixture, e.g. `data(named: "getMe.200.json")`.
    public static func data(named name: String) throws -> Data {
        try Data(contentsOf: fixturesDirectory.appendingPathComponent(name))
    }

    /// The first line of a one-line metadata file next to the fixtures (`CONTRACT_SHA`, `CONTRACT_SOURCE`).
    public static func metadata(_ name: String) throws -> String {
        let text = try String(contentsOf: contractDirectory.appendingPathComponent(name), encoding: .utf8)
        return text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
