//
//  CreateListScreen.swift
//  ChristmasTrackerUITests
//
//  UT2: page helper for the New List sheet. Elements are found only by accessibility identifier.
//

import XCTest

@MainActor
struct CreateListScreen {
    let app: XCUIApplication

    var nameField: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.CreateList.nameField] }
    var createButton: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.CreateList.createButton] }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 10) -> Bool {
        nameField.waitForExistence(timeout: timeout)
    }

    /// Waits until the sheet is gone (event-based, no sleeps).
    @discardableResult
    func waitUntilGone(timeout: TimeInterval = 15) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: gone, object: nameField)], timeout: timeout
        ) == .completed
    }

    func create(name: String) {
        nameField.tap()
        nameField.typeText(name)
        createButton.tap()
    }
}
