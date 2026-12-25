import QuireCore
import Testing

@Suite("SemanticVersion")
struct SemanticVersionTests {
    @Test(
        "parses MAJOR.MINOR.PATCH",
        arguments: [
            ("1.11.0", SemanticVersion(major: 1, minor: 11, patch: 0)),
            ("0.1.0", SemanticVersion(major: 0, minor: 1, patch: 0)),
            ("10.0.42", SemanticVersion(major: 10, minor: 0, patch: 42)),
        ])
    func parses(text: String, expected: SemanticVersion) {
        #expect(SemanticVersion(text) == expected)
    }

    @Test(
        "rejects anything that is not three non-negative integers",
        arguments: [
            "", "1", "1.2", "1.2.3.4", "1.2.x", "-1.0.0", "1..0", " 1.2.3", "1.2.3-rc1", "v1.2.3",
        ])
    func rejects(text: String) {
        #expect(SemanticVersion(text) == nil)
    }

    @Test("orders numerically, not lexically")
    func ordering() throws {
        let older = try #require(SemanticVersion("1.9.9"))
        let newer = try #require(SemanticVersion("1.11.0"))
        #expect(older < newer)
        #expect(SemanticVersion(major: 2, minor: 0, patch: 0) > newer)
        #expect(SemanticVersion(major: 1, minor: 11, patch: 1) > newer)
    }

    @Test("prints back to its canonical text")
    func description() {
        #expect(SemanticVersion(major: 1, minor: 11, patch: 0).description == "1.11.0")
    }
}
