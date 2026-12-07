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

    var themeField: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.CreateList.themeField] }
    var cancelButton: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.CreateList.cancelButton] }
    var yearPrevious: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.CreateList.yearPrevious] }
    var yearNext: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.CreateList.yearNext] }

    var banner: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.CreateList.banner] }
    var bannerRetry: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.CreateList.bannerRetry] }
    var openExistingButton: XCUIElement { app.buttons[UITestIdentifiers.CreateList.openExistingTitle] }

    func recipientRow(id: String) -> XCUIElement {
        app.descendants(matching: .any)[UITestIdentifiers.CreateList.recipient(id: id)]
    }

    /// Every radio row of the WHO IT'S FOR card (identifier `createList.recipient.<id>`).
    var recipientRows: XCUIElementQuery {
        app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", UITestIdentifiers.CreateList.recipientPrefix + ".")
        )
    }

    /// The text in the name field (the field's value).
    var nameText: String { (nameField.value as? String) ?? "" }

    var nameHasFocus: Bool { (nameField.value(forKey: "hasKeyboardFocus") as? Bool) ?? false }

    /// Taps the first radio row (You).
    func selfRowTap() { recipientRows.element(boundBy: 0).tap() }

    /// Focuses the name field with the caret at the end: a tap on the middle of a long text puts the caret there.
    func focusNameAtEnd() {
        // With several recipients the field sits below the first screen: scroll until it can be tapped.
        var swipes = 0
        while !nameField.isHittable, swipes < 4 {
            app.swipeUp()
            swipes += 1
        }
        nameField.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()
    }

    /// Removes the whole text of the name field (no select-all gesture, which is flaky in the simulator).
    func clearName() {
        focusNameAtEnd()
        let count = nameText.count
        nameField.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: count))
    }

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

    /// The name is prefilled (FRM1-3), so the field is cleared first.
    func create(name: String) {
        clearName()
        nameField.typeText(name)
        createButton.tap()
    }
}
