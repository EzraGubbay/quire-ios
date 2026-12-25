import Foundation
import Testing

@testable import QuireFeatures

/// One sample per `Route` case (two where an associated value is optional), with the feature entry it resolves to.
private let routes: [(route: Route, destination: FeatureDestination)] = [
    (.course(slug: "c1"), .courses(.course(slug: "c1"))),
    (.viewer(courseSlug: "c1", fileId: "f1", page: 3), .viewer(courseSlug: "c1", fileId: "f1", page: 3)),
    (.viewer(courseSlug: "c1", fileId: "f1", page: nil), .viewer(courseSlug: "c1", fileId: "f1", page: nil)),
    (.note(courseSlug: "c1", noteId: "n1"), .notes(courseSlug: "c1", noteId: "n1")),
    (.courseThreads(courseSlug: "c1", documentId: "f1"), .chat(.courseThreads(courseSlug: "c1", documentId: "f1"))),
    (.courseThreads(courseSlug: "c1", documentId: nil), .chat(.courseThreads(courseSlug: "c1", documentId: nil))),
    (.conversation(courseSlug: "c1", threadId: "t1"), .chat(.conversation(courseSlug: "c1", threadId: "t1"))),
    (.askAboutDocument(courseSlug: "c1", fileId: "f1"), .chat(.askAboutDocument(courseSlug: "c1", fileId: "f1"))),
    (.search, .search),
    (.uploads, .uploads),
    (.settings, .settings),
]

/// One key per `Route` case. Exhaustive on purpose, with no `default`: a new `Route` case does not compile until it
/// gets its own key here, and the new key fails `samplesCoverEveryCase` until `routes` samples it.
private enum RouteCase: CaseIterable {
    case course, viewer, note, courseThreads, conversation, askAboutDocument, search, uploads, settings

    init(_ route: Route) {
        switch route {
        case .course: self = .course
        case .viewer: self = .viewer
        case .note: self = .note
        case .courseThreads: self = .courseThreads
        case .conversation: self = .conversation
        case .askAboutDocument: self = .askAboutDocument
        case .search: self = .search
        case .uploads: self = .uploads
        case .settings: self = .settings
        }
    }
}

@Suite("Route registry")
struct RouteTests {
    @Test("every Route case is sampled")
    func samplesCoverEveryCase() {
        #expect(Set(routes.map { RouteCase($0.route) }) == Set(RouteCase.allCases))
    }

    @Test("every route resolves to its feature entry", arguments: routes)
    func resolves(route: Route, destination: FeatureDestination) {
        #expect(route.destination == destination)
    }

    @Test("every route round-trips through Codable", arguments: routes.map(\.route))
    func codable(route: Route) throws {
        let data = try JSONEncoder().encode([route])
        #expect(try JSONDecoder().decode([Route].self, from: data) == [route])
    }

    @Test("placeholder identifiers are placeholder-<feature>")
    func placeholderIdentifiers() {
        #expect(
            Feature.allCases.map(\.placeholderIdentifier) == [
                "placeholder-auth", "placeholder-courses", "placeholder-search", "placeholder-viewer",
                "placeholder-downloads", "placeholder-notes", "placeholder-chat", "placeholder-uploads",
                "placeholder-settings", "placeholder-notifications",
            ])
    }

    // Reads the source tree, which only the host can: the Simulator has no access to the checkout.
    #if os(macOS)
        @Test("every feature has its own Entry file and string table", arguments: Feature.allCases)
        func featureFiles(feature: Feature) throws {
            let name = feature.rawValue.capitalized
            let folder = URL(filePath: #filePath)
                .deletingLastPathComponent()
                .appending(path: "../../Sources/QuireFeatures/\(name)")
                .standardizedFileURL
            #expect(FileManager.default.fileExists(atPath: folder.appending(path: "\(name)Entry.swift").path))
            let table = try Data(contentsOf: folder.appending(path: "\(name).xcstrings"))
            let catalog = try #require(try JSONSerialization.jsonObject(with: table) as? [String: Any])
            #expect(catalog["sourceLanguage"] as? String == "en")
        }
    #endif
}
