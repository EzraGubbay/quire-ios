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
