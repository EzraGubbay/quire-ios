/// The paired session.
///
/// An `AppEnvironment` slot: the story that builds it adds the requirements here, and the matching members to
/// `UnimplementedSessionStore`.
public protocol SessionStoring: Sendable {}

/// The default until the live implementation is wired in `CompositionRoot`.
public struct UnimplementedSessionStore: SessionStoring {
    public init() {}
}
