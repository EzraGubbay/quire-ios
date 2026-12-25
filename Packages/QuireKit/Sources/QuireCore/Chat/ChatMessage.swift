/// `ChatMessage` of the mobile contract. `role` is `user` or `assistant`. `error` is a persisted failure note and
/// `failure` its structured form, nil exactly when `error` is (and absent from older servers).
public struct ChatMessage: Sendable, Hashable, Decodable {
    public let id: String
    public let role: String
    public let content: String
    public let citations: [Citation]
    public let error: String?
    public let failure: MessageFailure?
    public let createdAt: String

    public init(
        id: String,
        role: String,
        content: String,
        citations: [Citation] = [],
        error: String? = nil,
        failure: MessageFailure? = nil,
        createdAt: String
    ) {
        self.id = id
        self.role = role
        self.content = content
        self.citations = citations
        self.error = error
        self.failure = failure
        self.createdAt = createdAt
    }

    private enum CodingKeys: String, CodingKey {
        case id, role, content, citations, error, failure, createdAt
    }

    public init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try values.decode(String.self, forKey: .id),
            role: try values.decode(String.self, forKey: .role),
            content: try values.decode(String.self, forKey: .content),
            citations: try values.decodeIfPresent([Citation].self, forKey: .citations) ?? [],
            error: try values.decodeIfPresent(String.self, forKey: .error),
            failure: try values.decodeIfPresent(MessageFailure.self, forKey: .failure),
            createdAt: try values.decode(String.self, forKey: .createdAt))
    }
}

/// Why a persisted assistant answer failed: the `error` event that ended the turn.
public struct MessageFailure: Sendable, Hashable, Decodable {
    public let code: String
    public let message: String
    public let retryable: Bool?
    public let kind: String?

    public init(code: String, message: String, retryable: Bool? = nil, kind: String? = nil) {
        self.code = code
        self.message = message
        self.retryable = retryable
        self.kind = kind
    }
}
