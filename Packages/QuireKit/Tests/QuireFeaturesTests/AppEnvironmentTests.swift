import Testing

@testable import QuireFeatures

@Suite("AppEnvironment")
struct AppEnvironmentTests {
    @Test("version text is \"version (build)\"")
    func versionText() {
        #expect(AppInfo(version: "0.1.0", build: "42").displayText == "0.1.0 (42)")
    }

    @Test("the preview environment does no I/O and has placeholder values")
    func preview() {
        #expect(AppEnvironment.preview.appInfo == AppInfo(version: "0.0.0", build: "0"))
    }
}
