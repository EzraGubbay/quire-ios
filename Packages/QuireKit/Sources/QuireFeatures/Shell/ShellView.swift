import QuireDesignSystem
import SwiftUI

/// The tab shell: Courses, Downloads and Chats, each with its own `NavigationStack`, so switching tabs keeps every
/// stack and scroll position. Settings is pushed from the toolbar of each tab root.
///
/// Accessibility identifiers reuse Android's E2 test tags unchanged (docs/e2e/iE2-shell.md).
public struct ShellView: View {
    @Bindable private var router: Router
    @SceneStorage("quire.router") private var storedNavigation: Data?

    public init(router: Router) {
        self.router = router
    }

    public var body: some View {
        TabView(selection: Binding(get: { router.selectedTab }, set: { router.select($0) })) {
            Tab(value: AppTab.courses) {
                stack(for: .courses) { CoursesScreen() }
            } label: {
                Label("Courses", systemImage: "books.vertical")
                    .accessibilityIdentifier("nav-courses")
            }
            Tab(value: AppTab.downloads) {
                stack(for: .downloads) { DownloadsScreen() }
            } label: {
                Label("Downloads", systemImage: "arrow.down.circle")
                    .accessibilityIdentifier("nav-downloads")
            }
            Tab(value: AppTab.chats) {
                stack(for: .chats) { ChatsScreen() }
            } label: {
                Label("Chats", systemImage: "bubble.left.and.text.bubble.right")
                    .accessibilityIdentifier("nav-chats")
            }
        }
        .quireTheme()
        .onAppear {
            if let storedNavigation { router.restore(from: storedNavigation) }
        }
        .onChange(of: router.encodedState()) { _, state in
            storedNavigation = state
        }
    }

    private func stack<Root: View>(for tab: AppTab, @ViewBuilder root: () -> Root) -> some View {
        NavigationStack(path: Binding(get: { router.path(for: tab) }, set: { router.setPath($0, for: tab) })) {
            root()
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            router.push(.settings)
                        } label: {
                            Label("Settings", systemImage: "gearshape")
                        }
                        .accessibilityIdentifier("action-settings")
                    }
                }
                .navigationDestination(for: Route.self) { route in
                    RouteDestination(route: route)
                }
        }
    }
}

/// Maps a `Route` to its screen. Feature stories replace their placeholder case here.
struct RouteDestination: View {
    let route: Route

    var body: some View {
        switch route {
        case .settings:
            SettingsScreen()
        case .course, .viewer, .note, .courseThreads, .conversation, .search, .uploads:
            PlaceholderScreen("Coming soon", systemImage: "hammer", message: "This screen is not built yet.")
                .accessibilityElement(children: .contain)
                .accessibilityIdentifier("screen-placeholder")
        }
    }
}

#Preview("Shell") {
    ShellView(router: Router())
}

#Preview("Shell · dark RTL") {
    ShellView(router: Router())
        .preferredColorScheme(.dark)
        .environment(\.layoutDirection, .rightToLeft)
}
