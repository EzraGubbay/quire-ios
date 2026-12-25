import Foundation

/// The label a course file can carry, in display order.
public enum FileType: String, Sendable, Hashable, CaseIterable, Codable {
    case lecture, recitation, homework, exam, book, paper, other

    /// Server label to type; unknown labels fall back to `other`, so a new server type never breaks the app.
    public init(wire label: String) {
        self = FileType(rawValue: label.lowercased()) ?? .other
    }

    /// The name of one file of this type.
    public var label: String {
        switch self {
        case .lecture: "Lecture"
        case .recitation: "Recitation"
        case .homework: "Homework"
        case .exam: "Exam"
        case .book: "Book"
        case .paper: "Paper"
        case .other: "Other"
        }
    }

    /// The heading of a group of files of this type.
    public var groupLabel: String {
        switch self {
        case .lecture, .recitation, .exam, .book, .paper: label + "s"
        case .homework, .other: label
        }
    }

    /// Types selected from persisted raw values; unknown entries are ignored.
    public static func selection(fromTags tags: [String]?) -> Set<FileType> {
        Set((tags ?? []).compactMap(FileType.init(rawValue:)))
    }
}

/// A file's downloadable formats.
public enum FileFormat: Sendable, Hashable {
    case pdf, original, markdown
}

/// One file of a course, as the Files tab needs it.
public struct CourseFile: Sendable, Hashable, Identifiable {
    public let fileId: String
    public let courseSlug: String
    public let title: String
    public let type: FileType
    public let sessionNumber: Int?
    public let sessionTitle: String?
    public let folder: String?
    public let pageCount: Int?
    public let sizeBytes: Int64?
    public let hasPdf: Bool
    public let hasOriginal: Bool
    public let hasMarkdown: Bool
    /// ISO-8601 UTC text as the server sent it, so it orders lexically.
    public let updatedAt: String
    /// Position in the web file list, 0 first (contract 1.6); 0 for every file from an older server.
    public let order: Int

    public var id: String { fileId }

    public init(
        fileId: String,
        courseSlug: String,
        title: String,
        type: FileType,
        sessionNumber: Int?,
        sessionTitle: String?,
        folder: String?,
        pageCount: Int?,
        sizeBytes: Int64?,
        hasPdf: Bool,
        hasOriginal: Bool,
        hasMarkdown: Bool,
        updatedAt: String,
        order: Int = 0
    ) {
        self.fileId = fileId
        self.courseSlug = courseSlug
        self.title = title
        self.type = type
        self.sessionNumber = sessionNumber
        self.sessionTitle = sessionTitle
        self.folder = folder
        self.pageCount = pageCount
        self.sizeBytes = sizeBytes
        self.hasPdf = hasPdf
        self.hasOriginal = hasOriginal
        self.hasMarkdown = hasMarkdown
        self.updatedAt = updatedAt
        self.order = order
    }

    public var formats: [FileFormat] {
        [(hasPdf, FileFormat.pdf), (hasOriginal, .original), (hasMarkdown, .markdown)].filter(\.0).map(\.1)
    }

    /// Session or folder the file belongs to, for the info sheet; `nil` when it has neither.
    public var location: String? {
        [sessionTitle, folder].compactMap(\.self)
            .first { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    }
}
