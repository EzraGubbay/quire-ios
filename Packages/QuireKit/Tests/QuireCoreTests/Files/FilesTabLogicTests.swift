import QuireCore
import Testing

private func file(
    _ id: String,
    _ type: FileType = .lecture,
    title: String? = nil,
    updatedAt: String = "2026-01-01T00:00:00Z",
    order: Int = 0,
    sessionTitle: String? = nil,
    folder: String? = nil,
    hasPdf: Bool = true,
    hasOriginal: Bool = false,
    hasMarkdown: Bool = false
) -> CourseFile {
    CourseFile(
        fileId: id, courseSlug: "signals", title: title ?? id, type: type, sessionNumber: nil,
        sessionTitle: sessionTitle, folder: folder, pageCount: nil, sizeBytes: 1, hasPdf: hasPdf,
        hasOriginal: hasOriginal, hasMarkdown: hasMarkdown, updatedAt: updatedAt, order: order)
}

/// Mirrors Android's `FilesTabLogicTest`, plus the server `order` field.
@Suite("FilesTabLogic")
struct FilesTabLogicTests {
    private let all = FileType.allCases.map { file("f-\($0.rawValue)", $0) }

    struct FilterCase: Sendable {
        let selected: Set<FileType>
        let expected: [FileType]
    }

    static let filters: [FilterCase] =
        [FilterCase(selected: [], expected: FileType.allCases)]
        + FileType.allCases.map { FilterCase(selected: [$0], expected: [$0]) }
        + [FilterCase(selected: [.exam, .book], expected: [.exam, .book])]

    @Test("filters to the union of the selected types; nothing selected keeps everything", arguments: filters)
    func filter(row: FilterCase) {
        #expect(all.filtered(by: row.selected).map(\.type) == row.expected)
    }

    struct SortCase: Sendable, CustomTestStringConvertible {
        let name: String
        let sort: FileSort
        let files: [CourseFile]
        let expected: [String]
        var testDescription: String { name }
    }

    static let sorts: [SortCase] = [
        SortCase(
            name: "course order keeps the incoming order", sort: .courseOrder,
            files: [file("b"), file("a"), file("c")], expected: ["b", "a", "c"]),
        SortCase(
            name: "course order follows the server order field", sort: .courseOrder,
            files: [file("c", order: 2), file("a", order: 0), file("b", order: 1)], expected: ["a", "b", "c"]),
        SortCase(
            name: "title is case-insensitive", sort: .title,
            files: [file("1", title: "beta"), file("2", title: "Alpha"), file("3", title: "gamma")],
            expected: ["2", "1", "3"]),
        SortCase(
            name: "equal titles keep the incoming order", sort: .title,
            files: [file("2", title: "A"), file("1", title: "a"), file("3", title: "A")], expected: ["2", "1", "3"]),
        SortCase(
            name: "recent is newest first", sort: .recent,
            files: [
                file("old", updatedAt: "2026-01-01T00:00:00Z"),
                file("new", updatedAt: "2026-03-01T00:00:00Z"),
                file("mid", updatedAt: "2026-02-01T00:00:00Z"),
            ], expected: ["new", "mid", "old"]),
    ]

    @Test("sorts", arguments: sorts)
    func sort(row: SortCase) {
        #expect(row.files.sorted(by: row.sort).map(\.fileId) == row.expected)
    }

    struct ViewCase: Sendable, CustomTestStringConvertible {
        let name: String
        let files: [CourseFile]
        var selected: Set<FileType> = []
        var sort = FileSort.courseOrder
        let groups: [FileType]
        let ids: [[String]]
        let available: [FileType]
        var testDescription: String { name }
    }

    static let views: [ViewCase] = [
        ViewCase(
            name: "no match gives no groups", files: [file("a")], selected: [.exam], groups: [], ids: [],
            available: [.lecture]),
        ViewCase(name: "no files give no groups or chips", files: [], sort: .title, groups: [], ids: [], available: []),
        ViewCase(
            name: "groups follow type order and drop empty ones",
            files: [file("e", .exam), file("l", .lecture), file("o", .other)],
            groups: [.lecture, .exam, .other], ids: [["l"], ["e"], ["o"]], available: [.lecture, .exam, .other]),
        ViewCase(
            name: "sort applies within each group",
            files: [file("l2", title: "B"), file("e1", .exam, title: "Z"), file("l1", title: "A")], sort: .title,
            groups: [.lecture, .exam], ids: [["l1", "l2"], ["e1"]], available: [.lecture, .exam]),
    ]

    @Test("builds the grouped view", arguments: views)
    func view(row: ViewCase) {
        let view = FilesView(files: row.files, selected: row.selected, sort: row.sort)
        #expect(view.selectedTypes == row.selected)
        #expect(view.sort == row.sort)
        #expect(view.groups.map(\.type) == row.groups)
        #expect(view.groups.map { $0.files.map(\.fileId) } == row.ids)
        #expect(view.availableTypes == row.available)
    }

    @Test(
        "restores selected types, ignoring unknown tags",
        arguments: [(["exam", "bogus"], Set([FileType.exam])), ([], []), (nil, [])] as [([String]?, Set<FileType>)])
    func selectedTypes(tags: [String]?, expected: Set<FileType>) {
        #expect(FileType.selection(fromTags: tags) == expected)
    }

    @Test(
        "restores the sort, falling back to course order",
        arguments: [("title", FileSort.title), ("recent", .recent), (nil, .courseOrder), ("nope", .courseOrder)]
            as [(String?, FileSort)])
    func sortKey(key: String?, expected: FileSort) {
        #expect(FileSort(key: key) == expected)
    }

    @Test(
        "maps server labels, unknown ones to other",
        arguments: [("lecture", FileType.lecture), ("Exam", .exam), ("syllabus", .other), ("", .other)])
    func wire(label: String, expected: FileType) {
        #expect(FileType(wire: label) == expected)
    }

    @Test(
        "labels every type, singular and plural",
        arguments: [
            (FileType.lecture, "Lecture", "Lectures"), (.recitation, "Recitation", "Recitations"),
            (.homework, "Homework", "Homework"), (.exam, "Exam", "Exams"), (.book, "Book", "Books"),
            (.paper, "Paper", "Papers"), (.other, "Other", "Other"),
        ])
    func labels(type: FileType, label: String, groupLabel: String) {
        #expect(type.label == label)
        #expect(type.groupLabel == groupLabel)
    }

    @Test(
        "derives formats from the flags",
        arguments: [
            (file("a", hasMarkdown: true), [FileFormat.pdf, .markdown]),
            (file("a", hasPdf: false, hasOriginal: true), [.original]),
            (file("a", hasPdf: false), []),
        ])
    func formats(input: CourseFile, expected: [FileFormat]) {
        #expect(input.formats == expected)
    }

    @Test(
        "locates a file by session, then folder",
        arguments: [
            (file("a", sessionTitle: "Lecture 1", folder: "f"), "Lecture 1"),
            (file("a", folder: "Slides"), "Slides"),
            (file("a", sessionTitle: " "), nil),
        ] as [(CourseFile, String?)])
    func location(input: CourseFile, expected: String?) {
        #expect(input.location == expected)
    }
}
