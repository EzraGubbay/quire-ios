import QuireDesignSystem
import SwiftUI

/// Settings, pushed from the toolbar. Appearance, account and licences arrive with iE2-S5 and iE3-S5.
struct SettingsScreen: View {
    @Environment(\.appEnvironment) private var environment

    var body: some View {
        List {
            Section("About") {
                LabeledContent("Version", value: environment.appInfo.displayText)
                    .accessibilityIdentifier("setting-version")
            }
        }
        .navigationTitle("Settings")
        .accessibilityIdentifier("screen-settings")
    }
}
