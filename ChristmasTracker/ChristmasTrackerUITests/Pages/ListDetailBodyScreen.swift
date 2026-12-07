//
//  ListDetailBodyScreen.swift
//  ChristmasTrackerUITests
//
//  LST1-6b: page helper for the list detail body shown by the scenario host (`-uiTestListDetailBody <scenario>`).
//  Elements are found by identifier.
//

import XCTest

@MainActor
struct ListDetailBodyScreen {
    let app: XCUIApplication

    /// Launches the host with one fixture scenario (mock mode, animations off, light).
    static func launch(scenario: String, dynamicType: String? = nil) -> ListDetailBodyScreen {
        let app = XCUIApplication()
        app.launchArguments = UITestLaunch.arguments(dynamicType: dynamicType) + ["-uiTestListDetailBody", scenario]
        app.launch()
        return ListDetailBodyScreen(app: app)
    }

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    var root: XCUIElement { element(UITestIdentifiers.ListDetail.root) }
    var sentence: XCUIElement { element(UITestIdentifiers.ListBody.sentence) }
    var statSpent: XCUIElement { element(UITestIdentifiers.ListBody.statSpent) }
    var addButton: XCUIElement { element(UITestIdentifiers.ListBody.add) }
    var headerAvatar: XCUIElement { element(UITestIdentifiers.ListBody.headerAvatar) }

    func row(id: String) -> XCUIElement { element(UITestIdentifiers.ListBody.item(id: id)) }
    func buy(id: String) -> XCUIElement { element(UITestIdentifiers.ListBody.buy(id: id)) }

    /// Every Buy button on the screen (identifier ending in `.buy`).
    var buyButtons: XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier ENDSWITH %@", UITestIdentifiers.ListBody.buySuffix)
        )
    }

    /// Every stat cell on the screen.
    var statCells: XCUIElementQuery {
        app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "list.stat."))
    }

    /// Every item row (not the Buy buttons).
    var rows: XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(
                format: "identifier BEGINSWITH %@ AND NOT (identifier ENDSWITH %@)",
                UITestIdentifiers.ListBody.itemPrefix + ".", UITestIdentifiers.ListBody.buySuffix
            )
        )
    }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 20) -> Bool {
        root.waitForExistence(timeout: timeout)
    }
}
