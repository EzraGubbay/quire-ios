import Foundation

/// The vendored mobile contract (`Sources/QuireAPI/Contract`, byte-identical copies from quire) as test resources.
/// It is bundled into QuireTestSupport through a symlink, so tests read it the same way on macOS (`swift test`)
/// and on the Simulator. It is never part of the app.
public enum ContractFixtures {
    /// The bundled `Contract` directory.
    public static var contractDirectory: URL {
        guard let url = Bundle.module.url(forResource: "Contract", withExtension: nil) else {
            preconditionFailure("Contract resources missing from QuireTestSupport")
        }
        return url
    }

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
