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

    /// The first list row, if any is shown. Matches by identifier prefix, so it works with the plain
    /// `dashboard.listRow` and the per-list `dashboard.listRow.<id>` identifiers.
    var firstListRow: XCUIElement {
        let prefix = NSPredicate(format: "identifier BEGINSWITH %@", UITestIdentifiers.Dashboard.listRowPrefix)
        return app.descendants(matching: .any).matching(prefix).firstMatch
    }

    /// The row of one list, found by `dashboard.listRow.<id>`.
    func listRow(id: String) -> XCUIElement {
        app.descendants(matching: .any)[UITestIdentifiers.Dashboard.listRow(id: id)]
    }

    var newListButton: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.Dashboard.newListButton] }

    @discardableResult
    func waitForListRow(timeout: TimeInterval = 15) -> Bool {
        firstListRow.waitForExistence(timeout: timeout)
    }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 15) -> Bool {
        root.waitForExistence(timeout: timeout)
    }
}
