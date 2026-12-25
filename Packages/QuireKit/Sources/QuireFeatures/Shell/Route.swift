/// Every pushed destination in the app. Routes are `Codable` so the navigation stacks survive process death
/// (`@SceneStorage`), and value-typed so deep links and notification taps can build a real back stack.
///
/// The set is complete (docs/spec/architecture.md §3) and frozen: feature stories never add a case or edit the
/// switch in `RouteDestinations.swift`, they replace the body of their own `<Feature>/<Feature>Entry.swift`.
public enum Route: Hashable, Codable, Sendable {
    case course(slug: String)
    case viewer(courseSlug: String, fileId: String, page: Int?)
    case note(courseSlug: String, noteId: String)
    case courseThreads(courseSlug: String, documentId: String?)
    case conversation(courseSlug: String, threadId: String)
    /// Get-or-create the thread of one document, then show its conversation.
    case askAboutDocument(courseSlug: String, fileId: String)
    case search
    case uploads
    case settings
}
