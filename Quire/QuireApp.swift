import QuireCore
import QuireDesignSystem
import QuireFeatures
import SwiftUI

/// The app's entry point: builds long-lived objects once (`CompositionRoot`) and hands them to the feature layer.
@main
struct QuireApp: App {
    @State private var router = Router()
    private let launch: LaunchConfiguration
    private let environment: AppEnvironment

    init() {
        let launch = LaunchConfiguration(processInfo: .processInfo)
        self.launch = launch
        environment = CompositionRoot.makeEnvironment(launch: launch)
        if launch.isUITest {
            UIView.setAnimationsEnabled(false)
            Self.prepareTestStorage(for: launch)
        }
    }

    private static func prepareTestStorage(for launch: LaunchConfiguration) {
        let group = AppIdentifiers.appGroup
        guard let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) else {
            fatalError("UI test: no App Group container")
        }
        do {
            try launch.prepareStorage(in: container)
        } catch {
            fatalError("UI test: cannot prepare storage: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            ShellView(router: router)
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("app-root")
                .environment(\.appEnvironment, environment)
                .transaction { transaction in
                    if launch.isUITest { transaction.disablesAnimations = true }
                }
        }
    }
}
