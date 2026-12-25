import QuireCore
import Testing

/// Mirrors the version cases of Android's `UploadLimitsStoreTest`: `major.minor`, numeric, unparseable is "no".
@Suite("ContractGate")
struct ContractGateTests {
    struct Case: Sendable, CustomTestStringConvertible {
        let apiVersion: String
        let autoKind: Bool
        let changeFeed: Bool
        var needsUpdate = false
        var testDescription: String { apiVersion.debugDescription }
    }

    static let cases: [Case] = [
        Case(apiVersion: "1.0.0", autoKind: false, changeFeed: false),
        Case(apiVersion: "1.9.0", autoKind: false, changeFeed: false),
        Case(apiVersion: "1.9.9", autoKind: false, changeFeed: false),
        Case(apiVersion: "1.9.3", autoKind: false, changeFeed: false),
        Case(apiVersion: "1.10", autoKind: true, changeFeed: false),
        Case(apiVersion: "1.20.1", autoKind: true, changeFeed: true),
        Case(apiVersion: "0.99.0", autoKind: false, changeFeed: false, needsUpdate: true),
        Case(apiVersion: "1.x.0", autoKind: false, changeFeed: false),
        Case(apiVersion: "1.10.0", autoKind: true, changeFeed: false),
        Case(apiVersion: "1.11.0", autoKind: true, changeFeed: true),
        Case(apiVersion: "1.12", autoKind: true, changeFeed: true),
        Case(apiVersion: "2.0.0", autoKind: true, changeFeed: true),
        Case(apiVersion: "0.9.0", autoKind: false, changeFeed: false, needsUpdate: true),
        Case(apiVersion: "", autoKind: false, changeFeed: false),
        Case(apiVersion: "1", autoKind: false, changeFeed: false),
        Case(apiVersion: "abc", autoKind: false, changeFeed: false),
        Case(apiVersion: "garbage", autoKind: false, changeFeed: false),
        Case(apiVersion: "1..0", autoKind: false, changeFeed: false),
    ]

    @Test("switches features by the server's contract version", arguments: cases)
    func gate(row: Case) {
        let gate = ContractGate(apiVersion: row.apiVersion)
        #expect(gate.supportsAutoKind == row.autoKind)
        #expect(gate.supportsChangeFeed == row.changeFeed)
        #expect(gate.requiresServerUpdate == row.needsUpdate)
    }

    @Test("the minimum is any v1 server, as on Android")
    func minimum() {
        #expect(ContractGate.minimumContractVersion == SemanticVersion(major: 1, minor: 0, patch: 0))
    }
}
