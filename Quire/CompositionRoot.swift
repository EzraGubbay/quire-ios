import Foundation
import QuireFeatures

/// Builds the live `AppEnvironment`. The only place that knows concrete types; features see protocols.
/// Later stories append one line per new slot (see `AppEnvironment`).
enum CompositionRoot {
    static func makeEnvironment(bundle: Bundle = .main, launch: LaunchConfiguration) -> AppEnvironment {
        AppEnvironment(appInfo: appInfo(from: bundle))
    }

    static func appInfo(from bundle: Bundle) -> AppInfo {
        let info = bundle.infoDictionary ?? [:]
        return AppInfo(
            version: info["CFBundleShortVersionString"] as? String ?? "?",
            build: info["CFBundleVersion"] as? String ?? "?"
        )
    }
}
