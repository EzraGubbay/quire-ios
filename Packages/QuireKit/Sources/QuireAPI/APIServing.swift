/// The mobile API.
///
/// An `AppEnvironment` slot: the story that builds it adds the requirements here, and the matching members to
/// `UnimplementedAPIClient`.
public protocol APIServing: Sendable {}

/// The default until the live implementation is wired in `CompositionRoot`.
public struct UnimplementedAPIClient: APIServing {
    public init() {}
}
