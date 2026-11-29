//
//  DashboardScreen.swift
//  ChristmasTrackerUITests
//
//  UT1b: page helper for the lists (dashboard) screen. Elements are found only by accessibility identifier.
//

import XCTest

@MainActor
struct DashboardScreen {
    let app: XCUIApplication

    var root: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.Dashboard.root] }
    var segmentPicker: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.Dashboard.segmentPicker] }

    /// The first list row, if any is shown.
    var firstListRow: XCUIElement {
        app.descendants(matching: .any).matching(identifier: UITestIdentifiers.Dashboard.listRow).firstMatch
    }

    @discardableResult
    func waitForListRow(timeout: TimeInterval = 15) -> Bool {
        firstListRow.waitForExistence(timeout: timeout)
    }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 15) -> Bool {
        root.waitForExistence(timeout: timeout)
    }
}
