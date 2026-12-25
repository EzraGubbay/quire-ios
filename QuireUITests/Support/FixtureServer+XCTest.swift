import QuireTestSupport
import XCTest

/// The journey fixtures (QuireUITests/Fixtures), bundled with the UI tests.
enum Fixtures {
    private final class BundleToken {}

    static var journey: FixtureDirectory {
        let bundle = Bundle(for: BundleToken.self)
        return FixtureDirectory(url: bundle.resourceURL ?? bundle.bundleURL)
    }
}

extension XCTestCase {
    /// A fresh fixture server for this test. At tear-down the test fails if any request had no route.
    @MainActor
    func startFixtureServer() async throws -> FixtureServer {
        let server = FixtureServer()
        try await server.start()
        // Tear-down blocks run last-first, so an app launched afterwards is terminated before this check.
        addTeardownBlock {
            await server.stop()
            if let report = server.unmatchedReport { XCTFail(report) }
        }
        return server
    }
}
