/// File downloads.
///
/// An `AppEnvironment` slot: the story that builds it adds the requirements here, and the matching members to
/// `UnimplementedDownloads`.
public protocol DownloadManaging: Sendable {}

/// The default until the live implementation is wired in `CompositionRoot`.
public struct UnimplementedDownloads: DownloadManaging {
    public init() {}
}
