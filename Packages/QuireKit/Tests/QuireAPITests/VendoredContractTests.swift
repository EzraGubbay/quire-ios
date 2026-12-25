import CryptoKit
import Foundation
import QuireAPI
import QuireCore
import QuireTestSupport
import Testing

/// Guards the vendored contract from hand edits: every file must still match the hashes quire published.
/// Re-vendor with `scripts/sync-contract.sh <ref>`; never edit these files to make a test pass.
@Suite("Vendored contract")
struct VendoredContractTests {
    private struct Index: Decodable {
        let contractVersion: String
        let generatedFrom: String
        let files: [String: String]
    }

    private func sha256(_ data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func index() throws -> Index {
        try JSONDecoder().decode(Index.self, from: ContractFixtures.data(named: "INDEX.json"))
    }

    @Test("CONTRACT_SHA is the sha256 of the vendored INDEX.json")
    func contractShaMatchesIndex() throws {
        let indexData = try ContractFixtures.data(named: "INDEX.json")
        #expect(try ContractFixtures.metadata("CONTRACT_SHA") == sha256(indexData))
    }

    @Test("every file listed in INDEX.json is vendored byte for byte, and nothing else is")
    func filesMatchIndex() throws {
        let index = try index()
        for (name, expected) in index.files {
            #expect(sha256(try ContractFixtures.data(named: name)) == expected, "\(name) differs from INDEX.json")
        }
        let present = try FileManager.default.contentsOfDirectory(atPath: ContractFixtures.fixturesDirectory.path)
        #expect(Set(present) == Set(index.files.keys).union(["INDEX.json"]))
    }

    @Test("the vendored OpenAPI spec is the one the fixtures were generated from")
    func openAPISpecMatchesGeneratedFrom() throws {
        let spec = try Data(contentsOf: ContractFixtures.openAPISpec)
        #expect(sha256(spec) == (try index().generatedFrom))
    }

    @Test("CONTRACT_SOURCE names the quire repo at a full commit")
    func contractSourceNamesACommit() throws {
        let source = try ContractFixtures.metadata("CONTRACT_SOURCE")
        #expect(source.wholeMatch(of: /EzraGubbay\/quire@[0-9a-f]{40}/) != nil)
    }

    @Test("the vendored contract is at least the app's minimum contract version")
    func vendoredVersionCoversMinimum() throws {
        let vendored = try #require(SemanticVersion(try index().contractVersion))
        #expect(vendored >= QuireAPI.minimumContractVersion)
    }

    @Test("every .json fixture is well-formed JSON")
    func jsonFixturesParse() throws {
        for name in try index().files.keys where name.hasSuffix(".json") {
            #expect(throws: Never.self, "\(name) is not valid JSON") {
                _ = try JSONSerialization.jsonObject(with: ContractFixtures.data(named: name))
            }
        }
    }
}
