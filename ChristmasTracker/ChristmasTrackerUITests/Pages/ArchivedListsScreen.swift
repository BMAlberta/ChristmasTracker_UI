//
//  ArchivedListsScreen.swift
//  ChristmasTrackerUITests
//
//  DSH1-S5: page helper for the archived lists screen (Rows style). Elements are found by identifier.
//  Each archived list is ONE element `archived.row.<id>`: label "NAME. TITLE.", no value (an archived
//  list shows no counts, tag or spend).
//

import XCTest

@MainActor
struct ArchivedListsScreen {
    let app: XCUIApplication

    var root: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.Archived.root] }

    func row(id: String) -> XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.Archived.row(id: id)] }

    /// Every row on the screen.
    var rows: XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", UITestIdentifiers.Archived.rowPrefix + ".")
        )
    }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 15) -> Bool {
        root.waitForExistence(timeout: timeout)
    }
}
