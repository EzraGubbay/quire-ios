import QuireCore

/// Client for the Quire mobile API (`/api/mobile/v1`).
///
/// The generated client, middlewares and error mapping land with iE3 (spike iE3-SP decides generated vs
/// hand-written). The vendored contract lives in `Contract/` and is refreshed only by `scripts/sync-contract.sh`.
public enum QuireAPI {
    /// The lowest server contract this app works with; checked against `GET /me` `apiVersion` after pairing and on
    /// launch (docs/spec/testing-and-release.md §7). Optional newer features are switched by version.
    public static let minimumContractVersion = SemanticVersion(major: 1, minor: 10, patch: 0)
}
