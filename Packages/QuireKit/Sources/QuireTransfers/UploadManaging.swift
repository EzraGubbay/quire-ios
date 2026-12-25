/// File uploads.
///
/// An `AppEnvironment` slot: the story that builds it adds the requirements here, and the matching members to
/// `UnimplementedUploads`.
public protocol UploadManaging: Sendable {}

/// The default until the live implementation is wired in `CompositionRoot`.
public struct UnimplementedUploads: UploadManaging {
    public init() {}
}
