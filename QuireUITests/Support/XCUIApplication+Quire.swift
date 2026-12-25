import XCTest

extension XCUIApplication {
    /// Launches the app under test with the UI-test flag (animations off, test overrides honoured) and stops the
    /// test at the first failure.
    static func launchQuire(for testCase: XCTestCase, extraArguments: [String] = []) -> XCUIApplication {
        testCase.continueAfterFailure = false
        let app = XCUIApplication()
        app.launchArguments = ["-UITest"] + extraArguments
        app.launch()
        return app
    }

    /// Any element with this accessibility identifier.
    func element(_ identifier: String) -> XCUIElement {
        descendants(matching: .any)[identifier].firstMatch
    }

    /// A tab bar item by its Android test tag. SwiftUI cannot put an identifier on a tab bar item, so the tag maps
    /// to the item's position, which follows `AppTab.allCases` (Courses, Downloads, Chats). Never use the label.
    func tab(_ tag: String) -> XCUIElement {
        let order = ["nav-courses", "nav-downloads", "nav-chats"]
        guard let index = order.firstIndex(of: tag) else {
            XCTFail("unknown tab tag \(tag)")
            return tabBars.buttons.element(boundBy: 0)
        }
        return tabBars.buttons.element(boundBy: index)
    }
}
