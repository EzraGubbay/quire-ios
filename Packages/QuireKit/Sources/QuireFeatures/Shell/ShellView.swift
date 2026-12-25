import QuireDesignSystem
import SwiftUI

/// The tab shell: Courses, Downloads and Chats, each with its own `NavigationStack`, so switching tabs keeps every
/// stack and scroll position. Settings is pushed from the toolbar of each tab root.
///
/// Accessibility identifiers reuse Android's E2 test tags unchanged (docs/e2e/iE2-shell.md). SwiftUI cannot set an
/// identifier on a tab bar item, so UI tests address tabs by position (`AppTab.allCases` order).
public struct ShellView: View {
    @Bindable private var router: Router
    @SceneStorage("quire.router") private var storedNavigation: Data?

    public init(router: Router) {
        self.router = router
    }

    public var body: some View {
        TabView(selection: Binding(get: { router.selectedTab }, set: { router.select($0) })) {
            Tab(value: AppTab.courses) {
                stack(for: .courses) { CoursesEntry(destination: .list) }
            } label: {
                Label("Courses", systemImage: "books.vertical")
            }
            Tab(value: AppTab.downloads) {
                stack(for: .downloads) { DownloadsEntry() }
            } label: {
                Label("Downloads", systemImage: "arrow.down.circle")
            }
            Tab(value: AppTab.chats) {
                stack(for: .chats) { ChatEntry(destination: .recent) }
            } label: {
                Label("Chats", systemImage: "bubble.left.and.text.bubble.right")
            }
        }
        // Feature screens navigate through `@Environment(Router.self)`.
        .environment(router)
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

#Preview("Shell") {
    ShellView(router: Router())
}

#Preview("Shell · dark RTL") {
    ShellView(router: Router())
        .preferredColorScheme(.dark)
        .environment(\.layoutDirection, .rightToLeft)
}
