import Foundation

/// A folder of journey fixtures, loaded by file name. A missing file throws, so a typo fails the test at set-up.
public struct FixtureDirectory: Sendable {
    public let url: URL

    public init(url: URL) {
        self.url = url
    }

    public func data(_ name: String) throws -> Data {
        try Data(contentsOf: url.appending(path: name))
    }
}
