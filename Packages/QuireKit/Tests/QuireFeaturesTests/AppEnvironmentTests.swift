import QuireAPI
import QuireSession
import QuireStore
import QuireSync
import QuireTransfers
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

    @Test("slots nobody has wired yet default to unimplemented stand-ins")
    func unimplementedSlots() {
        let environment = AppEnvironment(appInfo: AppInfo(version: "1", build: "1"))
        #expect(environment.apiClient is UnimplementedAPIClient)
        #expect(environment.chat is UnimplementedChatStream)
        #expect(environment.sessionStore is UnimplementedSessionStore)
        #expect(environment.library is UnimplementedLibraryStore)
        #expect(environment.downloads is UnimplementedDownloads)
        #expect(environment.uploads is UnimplementedUploads)
        #expect(environment.sync is UnimplementedSyncScheduler)
    }
}
