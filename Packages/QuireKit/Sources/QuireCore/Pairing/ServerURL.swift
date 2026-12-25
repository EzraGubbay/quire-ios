import Foundation

/// The transport rule for a Quire server address (Android's `ServerUrl`).
public enum ServerURL {
    private static let localHosts: Set<String> = ["localhost", "127.0.0.1", "10.0.2.2", "::1"]

    /// HTTPS always; cleartext only for simulator/localhost hosts and only when `allowCleartextLocal` (debug).
    public static func isAllowed(_ raw: String, allowCleartextLocal: Bool) -> Bool {
        guard let parts = URLComponents(string: raw), let scheme = parts.scheme?.lowercased(),
            scheme == "https" || scheme == "http"
        else { return false }
        // IPv6 literals may or may not come back bracketed, depending on the OS.
        let host = (parts.host ?? "").trimmingCharacters(in: CharacterSet(charactersIn: "[]")).lowercased()
        guard !host.isEmpty, host.rangeOfCharacter(from: .whitespacesAndNewlines) == nil else { return false }
        if let port = parts.port, !(1...65_535).contains(port) { return false }
        return scheme == "https" || (allowCleartextLocal && localHosts.contains(host))
    }
}
