//
//  ListDetailScreen.swift
//  ChristmasTrackerUITests
//
//  UT2: page helper for the list detail screen. Elements are found by accessibility identifier, except
//  item names, which are copy: those are found by label text and kept apart from identifier checks.
//

import XCTest

@MainActor
struct ListDetailScreen {
    let app: XCUIApplication

    var root: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.ListDetail.root] }
    var itemStatusMarkers: XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: UITestIdentifiers.ListDetail.itemStatus)
    }
    var purchaseCount: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.ListDetail.purchaseCount] }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 15) -> Bool {
        root.waitForExistence(timeout: timeout)
    }

    /// Copy: an element whose label contains the item name (item rows combine their texts into one label).
    func element(labelContaining text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }
}
