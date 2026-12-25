/// Background sync.
///
/// An `AppEnvironment` slot: the story that builds it adds the requirements here, and the matching members to
/// `UnimplementedSyncScheduler`.
public protocol SyncScheduling: Sendable {}

/// The default until the live implementation is wired in `CompositionRoot`.
public struct UnimplementedSyncScheduler: SyncScheduling {
    public init() {}
}
