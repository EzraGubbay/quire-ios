import Foundation
import QuireTestSupport
import Testing

@Suite("ContractFixtures")
struct ContractFixturesTests {
    @Test("finds the vendored contract from source")
    func locatesContract() throws {
        #expect(FileManager.default.fileExists(atPath: ContractFixtures.fixturesDirectory.path))
        #expect(FileManager.default.fileExists(atPath: ContractFixtures.openAPISpec.path))
        #expect(try !ContractFixtures.data(named: "getMe.200.json").isEmpty)
        #expect(try ContractFixtures.metadata("CONTRACT_SHA").count == 64)
    }

    @Test("a missing fixture throws instead of returning empty data")
    func missingFixtureThrows() {
        #expect(throws: (any Error).self) { try ContractFixtures.data(named: "nope.json") }
    }
}
