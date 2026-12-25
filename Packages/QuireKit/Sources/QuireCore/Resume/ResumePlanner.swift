import Foundation

/// The conditional-range headers for a (possibly resumed) content request. `nil` means "omit the header".
public struct RangeRequest: Sendable, Equatable {
    public let range: String?
    public let ifRange: String?

    public init(range: String?, ifRange: String?) {
        self.range = range
        self.ifRange = ifRange
    }
}

/// What to do with a content response, given the bytes already on disk.
public enum ResumeOutcome: Sendable, Equatable {
    /// 206 continuing exactly at the offset: append. `total` is the full size, `nil` when unknown.
    case append(total: Int64?)
    /// 200: the server sent the whole body (first download, or the ETag changed): truncate and write from zero.
    case restart(total: Int64?)
    /// 416 or a mismatched 206: drop the partial file and ask again from zero.
    case unsatisfiable
    /// Any other status; the caller classifies it.
    case unexpected(code: Int)
}

/// Pure Range / If-Range request building and response interpretation (Android's `ResumePlanner`).
public enum ResumePlanner {
    /// Resume only with a validator: bytes without an ETag cannot be trusted to belong to the current file, so
    /// they restart. `If-Range` makes the server answer 200 (whole body) instead of 206 when the ETag changed.
    public static func plan(partBytes: Int64, etag: String?) -> RangeRequest {
        guard partBytes > 0, let etag, !etag.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return RangeRequest(range: nil, ifRange: nil)
        }
        return RangeRequest(range: "bytes=\(partBytes)-", ifRange: etag)
    }

    /// `contentLength` is negative when the response did not declare one.
    public static func interpret(
        status: Int,
        contentRange: String?,
        contentLength: Int64,
        partBytes: Int64
    ) -> ResumeOutcome {
        switch status {
        case 200:
            return .restart(total: contentLength >= 0 ? contentLength : nil)
        case 206:
            let header = contentRange?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            guard let match = header.wholeMatch(of: /bytes ([0-9]+)-[0-9]+\/([0-9]+|\*)/),
                partBytes > 0, Int64(match.1) == partBytes
            else { return .unsatisfiable }
            return .append(total: Int64(match.2))
        case 416:
            return .unsatisfiable
        default:
            return .unexpected(code: status)
        }
    }
}
