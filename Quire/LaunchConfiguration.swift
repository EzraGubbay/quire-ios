import Foundation

/// How this process was launched. UI tests start the app with `-UITest` and point it at their fixture server with
/// `QUIRE_TEST_BASE_URL` (and `QUIRE_TEST_TOKEN` to skip pairing); see docs/spec/testing-and-release.md §2.
/// Test overrides are honoured only together with `-UITest`, so a stray environment variable never redirects a
/// normal launch.
nonisolated struct LaunchConfiguration: Equatable, Sendable {
    static let uiTestArgument = "-UITest"
    static let baseURLKey = "QUIRE_TEST_BASE_URL"
    static let tokenKey = "QUIRE_TEST_TOKEN"

    let isUITest: Bool
    /// Fixture-server origin; only `http` or `https` URLs with a host are accepted.
    let testBaseURL: URL?
    let testToken: String?

    init(arguments: [String], environment: [String: String]) {
        isUITest = arguments.contains(Self.uiTestArgument)
        guard isUITest else {
            testBaseURL = nil
            testToken = nil
            return
        }
        testBaseURL = environment[Self.baseURLKey].flatMap(Self.validatedURL)
        testToken = environment[Self.tokenKey].flatMap { $0.isEmpty ? nil : $0 }
    }

    init(processInfo: ProcessInfo) {
        self.init(arguments: processInfo.arguments, environment: processInfo.environment)
    }

    private static func validatedURL(_ text: String) -> URL? {
        guard let url = URL(string: text), let scheme = url.scheme?.lowercased(),
            scheme == "http" || scheme == "https", url.host() != nil
        else { return nil }
        return url
    }
}
