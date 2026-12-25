/// How the Files tab orders files inside each type group.
public enum FileSort: String, Sendable, Hashable, CaseIterable {
    case courseOrder = "course"
    case title
    case recent

    /// Restores a persisted sort; anything unknown is course order.
    public init(key: String?) {
        self = key.flatMap(FileSort.init(rawValue:)) ?? .courseOrder
    }
}

extension [CourseFile] {
    /// Keeps files of the selected types; an empty selection keeps everything.
    public func filtered(by selected: Set<FileType>) -> [CourseFile] {
        selected.isEmpty ? self : filter { selected.contains($0.type) }
    }

    /// Orders files; every sort is stable. Course order is the server's `order`, then the incoming order (the
    /// cache query supplies it, and it is all an older server without `order` gives).
    public func sorted(by sort: FileSort) -> [CourseFile] {
        switch sort {
        case .courseOrder: stablySorted { $0.order < $1.order }
        case .title: stablySorted { Self.titleKey($0).lexicographicallyPrecedes(Self.titleKey($1)) }
        case .recent: stablySorted { $0.updatedAt > $1.updatedAt }
        }
    }

    /// Case-insensitive and locale-independent, like Java's `String.CASE_INSENSITIVE_ORDER`.
    private static func titleKey(_ file: CourseFile) -> [UInt16] {
        [UInt16](file.title.uppercased().lowercased().utf16)
    }

    /// `sorted(by:)` does not promise stability, so ties fall back to the position.
    private func stablySorted(_ precedes: (CourseFile, CourseFile) -> Bool) -> [CourseFile] {
        enumerated()
            .sorted { lhs, rhs in
                if precedes(lhs.element, rhs.element) { return true }
                if precedes(rhs.element, lhs.element) { return false }
                return lhs.offset < rhs.offset
            }
            .map(\.element)
    }
}

/// One type's files, already filtered and sorted.
public struct FileGroup: Sendable, Equatable, Identifiable {
    public let type: FileType
    public let files: [CourseFile]

    public var id: FileType { type }
}

/// What the Files tab renders; `groups` is empty when nothing matches (the empty-result state).
public struct FilesView: Sendable, Equatable {
    public let selectedTypes: Set<FileType>
    public let sort: FileSort
    public let groups: [FileGroup]
    /// Types that have at least one file, in display order: the filter chips offered.
    public let availableTypes: [FileType]

    /// Filters, sorts and groups `files` by type in `FileType` order, dropping empty groups.
    public init(files: [CourseFile], selected: Set<FileType>, sort: FileSort) {
        let shown = files.filtered(by: selected).sorted(by: sort)
        selectedTypes = selected
        self.sort = sort
        groups = FileType.allCases.compactMap { type in
            let matching = shown.filter { $0.type == type }
            return matching.isEmpty ? nil : FileGroup(type: type, files: matching)
        }
        availableTypes = FileType.allCases.filter { type in files.contains { $0.type == type } }
    }
}
