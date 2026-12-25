import Foundation
import Observation

/// The single owner of navigation state: the selected tab and one stack per tab. Deep links (`quire://pair`),
/// notification taps and share-extension hand-offs all go through it (docs/spec/architecture.md §3).
@MainActor
@Observable
public final class Router {
    private struct State: Codable {
        var selectedTab: AppTab
        var paths: [AppTab: [Route]]
    }

    public private(set) var selectedTab: AppTab = .courses
    private var paths: [AppTab: [Route]] = [:]

    public init() {}

    /// The stack of `tab`, root excluded.
    public func path(for tab: AppTab) -> [Route] {
        paths[tab] ?? []
    }

    /// Replaces the stack of `tab` (used by `NavigationStack(path:)` bindings when the user navigates back).
    public func setPath(_ path: [Route], for tab: AppTab) {
        paths[tab] = path
    }

    /// Selects `tab`. Selecting the tab that is already selected pops it to its root, as iOS users expect.
    public func select(_ tab: AppTab) {
        if tab == selectedTab {
            paths[tab] = []
        } else {
            selectedTab = tab
        }
    }

    /// Pushes `route` onto the selected tab's stack.
    public func push(_ route: Route) {
        paths[selectedTab, default: []].append(route)
    }

    /// Switches to `tab` and replaces its stack with `stack`, e.g. Courses → course → viewer for a citation.
    public func open(_ stack: [Route], in tab: AppTab) {
        selectedTab = tab
        paths[tab] = stack
    }

    // MARK: Scene restoration

    /// The navigation state as JSON, for `@SceneStorage`.
    public func encodedState() -> Data? {
        try? JSONEncoder().encode(State(selectedTab: selectedTab, paths: paths))
    }

    /// Restores state written by `encodedState()`. Unreadable data (an older app version) is ignored.
    public func restore(from data: Data) {
        guard let state = try? JSONDecoder().decode(State.self, from: data) else { return }
        selectedTab = state.selectedTab
        paths = state.paths
    }
}
