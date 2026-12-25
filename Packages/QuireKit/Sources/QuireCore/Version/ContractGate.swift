/// What the server's `GET /me` `apiVersion` allows (docs/spec/testing-and-release.md §7). Like Android, only
/// `major.minor` is compared, numerically, and an unreadable version switches optional features off without
/// blocking the app.
public struct ContractGate: Sendable, Equatable {
    /// The oldest contract the app works against. Android enforces no floor beyond v1 itself.
    public static let minimumContractVersion = SemanticVersion(major: 1, minor: 0, patch: 0)

    private let version: SemanticVersion?

    public init(apiVersion: String) {
        let parts = apiVersion.split(separator: ".", omittingEmptySubsequences: false)
        if parts.count >= 2, let major = Int(parts[0]), let minor = Int(parts[1]) {
            version = SemanticVersion(major: major, minor: minor, patch: 0)
        } else {
            version = nil
        }
    }

    /// The server answered with a version below the floor: show "update the Quire server".
    public var requiresServerUpdate: Bool {
        version.map { $0 < Self.minimumContractVersion } ?? false
    }

    /// The server picks where a Notes-tab upload goes (`autoKind`, contract 1.10).
    public var supportsAutoKind: Bool { isAtLeast(major: 1, minor: 10) }

    /// `GET /changes` cursor sync (contract 1.11).
    public var supportsChangeFeed: Bool { isAtLeast(major: 1, minor: 11) }

    private func isAtLeast(major: Int, minor: Int) -> Bool {
        version.map { $0 >= SemanticVersion(major: major, minor: minor, patch: 0) } ?? false
    }
}
