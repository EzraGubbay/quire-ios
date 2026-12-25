import SwiftUI

/// The feature entry a `Route` leads to, with the values that entry receives.
enum FeatureDestination: Hashable {
    case courses(CoursesEntry.Destination)
    case viewer(courseSlug: String, fileId: String, page: Int?)
    case notes(courseSlug: String, noteId: String)
    case chat(ChatEntry.Destination)
    case search
    case uploads
    case settings
}

extension Route {
    /// Which feature entry shows this route.
    var destination: FeatureDestination {
        switch self {
        case .course(let slug):
            .courses(.course(slug: slug))
        case .viewer(let courseSlug, let fileId, let page):
            .viewer(courseSlug: courseSlug, fileId: fileId, page: page)
        case .note(let courseSlug, let noteId):
            .notes(courseSlug: courseSlug, noteId: noteId)
        case .courseThreads(let courseSlug, let documentId):
            .chat(.courseThreads(courseSlug: courseSlug, documentId: documentId))
        case .conversation(let courseSlug, let threadId):
            .chat(.conversation(courseSlug: courseSlug, threadId: threadId))
        case .askAboutDocument(let courseSlug, let fileId):
            .chat(.askAboutDocument(courseSlug: courseSlug, fileId: fileId))
        case .search:
            .search
        case .uploads:
            .uploads
        case .settings:
            .settings
        }
    }
}

/// Builds the feature entry of a `Route`. Frozen: a feature story changes its own Entry file, never this switch.
struct RouteDestination: View {
    let route: Route

    var body: some View {
        switch route.destination {
        case .courses(let destination):
            CoursesEntry(destination: destination)
        case .viewer(let courseSlug, let fileId, let page):
            ViewerEntry(courseSlug: courseSlug, fileId: fileId, page: page)
        case .notes(let courseSlug, let noteId):
            NotesEntry(courseSlug: courseSlug, noteId: noteId)
        case .chat(let destination):
            ChatEntry(destination: destination)
        case .search:
            SearchEntry()
        case .uploads:
            UploadsEntry()
        case .settings:
            SettingsEntry()
        }
    }
}
