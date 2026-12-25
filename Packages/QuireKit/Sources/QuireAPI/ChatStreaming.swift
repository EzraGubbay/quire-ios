/// Streaming chat replies.
///
/// An `AppEnvironment` slot: the story that builds it adds the requirements here, and the matching members to
/// `UnimplementedChatStream`.
public protocol ChatStreaming: Sendable {}

/// The default until the live implementation is wired in `CompositionRoot`.
public struct UnimplementedChatStream: ChatStreaming {
    public init() {}
}
