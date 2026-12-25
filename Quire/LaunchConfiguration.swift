import Foundation

/// How this process was launched. UI tests start the app with `-UITest` and point it at their fixture server with
/// `QUIRE_TEST_BASE_URL` (and `QUIRE_TEST_TOKEN` to skip pairing, `QUIRE_TEST_NAMESPACE` for empty storage); see
/// docs/spec/testing-and-release.md §2.
/// Test overrides are honoured only together with `-UITest`, so a stray environment variable never redirects a
/// normal launch.
nonisolated struct LaunchConfiguration: Equatable, Sendable {
    static let uiTestArgument = "-UITest"
    static let baseURLKey = "QUIRE_TEST_BASE_URL"
    static let tokenKey = "QUIRE_TEST_TOKEN"
    static let namespaceKey = "QUIRE_TEST_NAMESPACE"
    private static let testStorageFolder = "uitest"

    let isUITest: Bool
    /// Fixture-server origin; only `http` or `https` URLs with a host are accepted.
    let testBaseURL: URL?
    let testToken: String?
    /// Name of this UI test's private folder in the App Group; `nil` on a normal launch.
    let testNamespace: String?

    init(arguments: [String], environment: [String: String]) {
        isUITest = arguments.contains(Self.uiTestArgument)
        guard isUITest else {
            testBaseURL = nil
            testToken = nil
            testNamespace = nil
            return
        }
        testBaseURL = environment[Self.baseURLKey].flatMap(Self.validatedURL)
        testToken = environment[Self.tokenKey].flatMap { $0.isEmpty ? nil : $0 }
        testNamespace = environment[Self.namespaceKey].flatMap(Self.validatedNamespace) ?? "default"
    }

    init(processInfo: ProcessInfo) {
        self.init(arguments: processInfo.arguments, environment: processInfo.environment)
    }

    /// Where stored data goes: the container itself, or `uitest/<namespace>` inside it for a UI test.
    func storageDirectory(in container: URL) -> URL {
        guard let testNamespace else { return container }
        return container.appending(path: "\(Self.testStorageFolder)/\(testNamespace)", directoryHint: .isDirectory)
    }

    /// For a UI test: removes what earlier tests stored and creates this test's folder, which survives relaunches
    /// within the test. Does nothing on a normal launch.
    func prepareStorage(in container: URL) throws {
        guard let testNamespace else { return }
        let files = FileManager.default
        let all = container.appending(path: Self.testStorageFolder, directoryHint: .isDirectory)
        for name in (try? files.contentsOfDirectory(atPath: all.path())) ?? [] where name != testNamespace {
            try files.removeItem(at: all.appending(path: name))
        }
        try files.createDirectory(at: storageDirectory(in: container), withIntermediateDirectories: true)
    }

    private static func validatedNamespace(_ text: String) -> String? {
        text.wholeMatch(of: /[A-Za-z0-9-]+/) == nil ? nil : text
    }

    private static func validatedURL(_ text: String) -> URL? {
        guard let url = URL(string: text), let scheme = url.scheme?.lowercased(),
            scheme == "http" || scheme == "https", url.host() != nil
        else { return nil }
        return url
    }
}
