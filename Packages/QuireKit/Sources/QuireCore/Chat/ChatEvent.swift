/// One event of an in-flight answer. A stream is `user`, zero or more `delta`, then `done` or `error`.
public enum ChatEvent: Sendable, Equatable {
    /// The server persisted the user's question.
    case user(ChatMessage)
    /// Next chunk of the assistant answer; append to the bubble.
    case delta(String)
    /// The settled assistant message, with citations. Terminal.
    case done(ChatMessage)
    /// Terminal failure.
    case error(ChatError)

    public var isTerminal: Bool {
        switch self {
        case .done, .error: true
        case .user, .delta: false
        }
    }
}

/// The contract's closed `ErrorCode` enum. `unknown` only covers a future server value outside it.
public enum ChatErrorCode: String, Sendable {
    case unauthorized
    case notFound = "not_found"
    case invalidRequest = "invalid_request"
    case rateLimited = "rate_limited"
    case aiUnavailable = "ai_unavailable"
    case internalError = "internal"
    case pushUnavailable = "push_unavailable"
    case unknown
}

/// Why an answer failed. `kind` is an open hint for wording only. `retryable` is the server's verdict (the client's,
/// for a dropped connection) and alone decides whether Retry is offered.
public struct ChatError: Sendable, Equatable {
    public struct Kind: RawRepresentable, Sendable, Hashable {
        public let rawValue: String

        public init(rawValue: String) {
            self.rawValue = rawValue
        }

        public static let budget = Kind(rawValue: "budget")
        public static let network = Kind(rawValue: "network")
        public static let quota = Kind(rawValue: "quota")
    }

    public let code: ChatErrorCode
    public let kind: Kind?
    public let message: String
    public let retryable: Bool

    public init(code: ChatErrorCode, kind: Kind?, message: String, retryable: Bool) {
        self.code = code
        self.kind = kind
        self.message = message
        self.retryable = retryable
    }

    /// Only for a server before contract 1.3.0, which omits `retryable`. Never used when the field is present.
    public static func legacyRetryable(kind: Kind?) -> Bool {
        kind != .budget
    }
}
