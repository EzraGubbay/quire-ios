import Foundation

/// Incremental decoder of the answer stream: feed it the body's bytes in whatever chunks they arrive and get each
/// event as soon as its line is complete. A line is decoded only once it is whole, so neither a line nor a
/// multi-byte character split across chunks matters. Unknown event types and malformed lines are skipped (forward
/// compatible). Nothing is read past the first `done` or `error`. Mirrors Android's `NdjsonChatParser`.
public struct NDJSONChatDecoder: Sendable {
    private var line: [UInt8] = []

    /// False at the end of the body means the stream was cut short.
    public private(set) var didReachTerminalEvent = false

    public init() {}

    public mutating func consume(_ chunk: some Sequence<UInt8>) -> [ChatEvent] {
        var events: [ChatEvent] = []
        for byte in chunk {
            if didReachTerminalEvent { break }
            if byte == UInt8(ascii: "\n") {
                flush(into: &events)
            } else {
                line.append(byte)
            }
        }
        return events
    }

    /// Call at the end of the body: the last line may have no newline.
    public mutating func finish() -> [ChatEvent] {
        var events: [ChatEvent] = []
        if !didReachTerminalEvent { flush(into: &events) }
        return events
    }

    private mutating func flush(into events: inout [ChatEvent]) {
        defer { line.removeAll(keepingCapacity: true) }
        // Invalid UTF-8 becomes U+FFFD instead of losing the line, so not the failable initializer.
        // swiftlint:disable:next optional_data_string_conversion
        let text = String(decoding: line, as: UTF8.self)
        guard let event = try? JSONDecoder().decode(Line.self, from: Data(text.utf8)).event else { return }
        didReachTerminalEvent = event.isTerminal
        events.append(event)
    }
}

/// One line of the stream. `event` is nil for a type this client does not know.
private struct Line: Decodable {
    let event: ChatEvent?

    private enum CodingKeys: String, CodingKey {
        case type, text, message, code, kind, retryable
    }

    init(from decoder: any Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        switch try values.decodeIfPresent(String.self, forKey: .type) {
        case "user":
            event = .user(try values.decode(ChatMessage.self, forKey: .message))
        case "delta":
            event = .delta(try values.decodeIfPresent(String.self, forKey: .text) ?? "")
        case "done":
            event = .done(try values.decode(ChatMessage.self, forKey: .message))
        case "error":
            event = .error(try Self.error(from: values))
        default:
            event = nil
        }
    }

    private static func error(from values: KeyedDecodingContainer<CodingKeys>) throws -> ChatError {
        let code = try values.decodeIfPresent(String.self, forKey: .code).flatMap(ChatErrorCode.init(rawValue:))
        let kind = (try? values.decode(String.self, forKey: .kind)).map(ChatError.Kind.init(rawValue:))
        let retryable = try? values.decode(Bool.self, forKey: .retryable)
        return ChatError(
            code: code ?? .unknown,
            kind: kind,
            message: try values.decodeIfPresent(String.self, forKey: .message) ?? "",
            retryable: retryable ?? ChatError.legacyRetryable(kind: kind))
    }
}
