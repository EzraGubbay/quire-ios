import Foundation
import Testing

@testable import QuireFeatures

@MainActor
@Suite("Router")
struct RouterTests {
    @Test("starts on Courses with every stack empty")
    func initialState() {
        let router = Router()
        #expect(router.selectedTab == .courses)
        for tab in AppTab.allCases {
            #expect(router.path(for: tab).isEmpty)
        }
    }

    @Test("push goes onto the selected tab's stack only")
    func pushTargetsSelectedTab() {
        let router = Router()
        router.select(.downloads)
        router.push(.settings)
        #expect(router.path(for: .downloads) == [.settings])
        #expect(router.path(for: .courses).isEmpty)
        #expect(router.path(for: .chats).isEmpty)
    }

    @Test("switching tabs keeps each tab's stack")
    func switchingKeepsStacks() {
        let router = Router()
        router.push(.course(slug: "c1"))
        router.select(.chats)
        router.push(.search)
        router.select(.courses)
        #expect(router.path(for: .courses) == [.course(slug: "c1")])
        #expect(router.path(for: .chats) == [.search])
    }

    @Test("re-selecting the current tab pops it to its root")
    func reselectPopsToRoot() {
        let router = Router()
        router.push(.course(slug: "c1"))
        router.push(.settings)
        router.select(.courses)
        #expect(router.path(for: .courses).isEmpty)
    }

    @Test("open(_:in:) switches tab and builds the back stack")
    func openBuildsStack() {
        let router = Router()
        router.open([.course(slug: "c1"), .viewer(courseSlug: "c1", fileId: "f1", page: 3)], in: .courses)
        #expect(router.selectedTab == .courses)
        #expect(router.path(for: .courses) == [.course(slug: "c1"), .viewer(courseSlug: "c1", fileId: "f1", page: 3)])
    }

    @Test("state survives an encode/decode round trip (scene restoration)")
    func restoration() throws {
        let router = Router()
        router.push(.course(slug: "c1"))
        router.select(.chats)
        router.push(.conversation(courseSlug: "c1", threadId: "t1"))

        let restored = Router()
        restored.restore(from: try #require(router.encodedState()))
        #expect(restored.selectedTab == .chats)
        #expect(restored.path(for: .courses) == [.course(slug: "c1")])
        #expect(restored.path(for: .chats) == [.conversation(courseSlug: "c1", threadId: "t1")])
    }

    @Test("garbage restoration data is ignored")
    func badRestorationData() {
        let router = Router()
        router.push(.settings)
        router.restore(from: Data("not json".utf8))
        #expect(router.path(for: .courses) == [.settings])
    }
}
