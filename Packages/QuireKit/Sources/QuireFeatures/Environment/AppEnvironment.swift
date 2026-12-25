import QuireAPI
import QuireSession
import QuireStore
import QuireSync
import QuireTransfers
import SwiftUI

/// Everything a feature needs from the outside world, built once by the app's `CompositionRoot` and read with
/// `@Environment(\.appEnvironment)`. Replaces Hilt (docs/spec/architecture.md §3).
///
/// Conventions for later stories: add ONE protocol-typed slot per dependency (`var sessionStore: any SessionStoring`),
/// give it a fake in `preview`, and wire the live value in `Quire/CompositionRoot.swift`. Appends only; never
/// reorder or rename existing slots.
public struct AppEnvironment: Sendable {
    /// Version and build of the running app.
    public var appInfo: AppInfo
    public var apiClient: any APIServing
    public var chat: any ChatStreaming
    public var sessionStore: any SessionStoring
    public var library: any LibraryStoring
    public var downloads: any DownloadManaging
    public var uploads: any UploadManaging
    public var sync: any SyncScheduling

    public init(
        appInfo: AppInfo,
        apiClient: any APIServing = UnimplementedAPIClient(),
        chat: any ChatStreaming = UnimplementedChatStream(),
        sessionStore: any SessionStoring = UnimplementedSessionStore(),
        library: any LibraryStoring = UnimplementedLibraryStore(),
        downloads: any DownloadManaging = UnimplementedDownloads(),
        uploads: any UploadManaging = UnimplementedUploads(),
        sync: any SyncScheduling = UnimplementedSyncScheduler()
    ) {
        self.appInfo = appInfo
        self.apiClient = apiClient
        self.chat = chat
        self.sessionStore = sessionStore
        self.library = library
        self.downloads = downloads
        self.uploads = uploads
        self.sync = sync
    }

    /// Safe defaults for SwiftUI previews and view tests: fakes only, no I/O.
    public static let preview = AppEnvironment(appInfo: AppInfo(version: "0.0.0", build: "0"))
}

/// Version information shown in Settings and Diagnostics.
public struct AppInfo: Sendable, Equatable {
    public let version: String
    public let build: String

    public init(version: String, build: String) {
        self.version = version
        self.build = build
    }

    /// "0.1.0 (1)".
    public var displayText: String { "\(version) (\(build))" }
}

extension EnvironmentValues {
    @Entry public var appEnvironment: AppEnvironment = .preview
}
