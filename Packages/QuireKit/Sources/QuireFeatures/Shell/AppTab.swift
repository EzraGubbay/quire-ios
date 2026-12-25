/// The three top-level destinations. Courses is the start tab (Android's start destination).
public enum AppTab: String, CaseIterable, Codable, Sendable, Hashable {
    case courses
    case downloads
    case chats
}
