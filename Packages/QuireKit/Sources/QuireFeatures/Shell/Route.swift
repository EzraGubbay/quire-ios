/// Every pushed destination in the app. Routes are `Codable` so the navigation stacks survive process death
/// (`@SceneStorage`), and value-typed so deep links and notification taps can build a real back stack.
///
/// The full set from docs/spec/architecture.md §3 is declared up front so feature stories only fill in
/// `RouteDestination`; destinations without a feature yet show a placeholder.
public enum Route: Hashable, Codable, Sendable {
    case course(slug: String)
    case viewer(courseSlug: String, fileId: String, page: Int?)
    case note(courseSlug: String, noteId: String)
    case courseThreads(courseSlug: String, documentId: String?)
    case conversation(courseSlug: String, threadId: String)
    case search
    case uploads
    case settings
}
