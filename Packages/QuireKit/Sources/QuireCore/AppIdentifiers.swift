/// Identifiers that cannot change after the first TestFlight build (docs/spec/open-decisions.md D4). Shared by the
/// app and, later, its extensions.
public enum AppIdentifiers {
    public static let bundleIdentifier = "com.ezragubbay.quire"
    /// App Group holding the database, downloads and upload staging, shared with the extensions.
    public static let appGroup = "group.com.ezragubbay.quire"
    /// Keychain access group without the team prefix. The entitlement is
    /// `$(AppIdentifierPrefix)com.ezragubbay.quire`; the prefix is empty on unsigned Simulator builds.
    public static let keychainAccessGroupSuffix = "com.ezragubbay.quire"
    /// Custom URL scheme for pairing links (`quire://pair?…`).
    public static let urlScheme = "quire"
}
