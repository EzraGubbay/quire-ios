/// A source an answer cites (`Citation` of the mobile contract). It carries no web link: the app opens `id` at
/// `pageNo` in its own viewer.
public struct Citation: Sendable, Hashable, Decodable {
    /// Open string set: a kind the app does not know is kept, listed and not openable.
    public struct Kind: RawRepresentable, Sendable, Hashable, Decodable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public static let document = Kind(rawValue: "document")
    }

    public let n: Int
    public let kind: Kind
    public let id: String
    public let title: String
    public let pageNo: Int?

    public init(n: Int, kind: Kind, id: String, title: String, pageNo: Int? = nil) {
        self.n = n
        self.kind = kind
        self.id = id
        self.title = title
        self.pageNo = pageNo
    }

    /// Only documents open (in the PDF viewer).
    public var isOpenable: Bool { kind == .document }

    /// Where this citation opens, or nil when it cannot be opened.
    public func viewerTarget(course: String) -> CitationViewerTarget? {
        isOpenable ? CitationViewerTarget(course: course, fileId: id, page: pageNo) : nil
    }

    /// "Title, p. 7" (`pageLabel` is the localized page abbreviation), or just the title when the page is unknown.
    public func sourceLabel(pageLabel: String) -> String {
        guard let pageNo else { return title }
        return "\(title), \(pageLabel) \(pageNo)"
    }
}

/// A file (and page) of a course that a citation points at.
public struct CitationViewerTarget: Sendable, Hashable {
    public let course: String
    public let fileId: String
    public let page: Int?

    public init(course: String, fileId: String, page: Int?) {
        self.course = course
        self.fileId = fileId
        self.page = page
    }
}
