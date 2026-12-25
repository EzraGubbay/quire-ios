/// The local library database.
///
/// An `AppEnvironment` slot: the story that builds it adds the requirements here, and the matching members to
/// `UnimplementedLibraryStore`.
public protocol LibraryStoring: Sendable {}

/// The default until the live implementation is wired in `CompositionRoot`.
public struct UnimplementedLibraryStore: LibraryStoring {
    public init() {}
}
