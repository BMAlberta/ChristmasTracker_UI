//
//  EditListScreen.swift
//  ChristmasTrackerUITests
//
//  FRM1-4: page helper for the Edit list sheet. Elements are found only by accessibility identifier.
//

import XCTest

@MainActor
struct EditListScreen {
    let app: XCUIApplication

    private func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier] }

    var nameField: XCUIElement { element(UITestIdentifiers.EditList.nameField) }
    var themeField: XCUIElement { element(UITestIdentifiers.EditList.themeField) }
    var emailField: XCUIElement { element(UITestIdentifiers.EditList.coOwnerEmailField) }
    var saveButton: XCUIElement { element(UITestIdentifiers.EditList.saveButton) }
    var closeButton: XCUIElement { element(UITestIdentifiers.EditList.cancelButton) }
    var removeButton: XCUIElement { element(UITestIdentifiers.EditList.removeCoOwnerButton) }
    var changeButton: XCUIElement { element(UITestIdentifiers.EditList.coOwnerChange) }
    var addRow: XCUIElement { element(UITestIdentifiers.EditList.coOwnerAdd) }
    var coOwnerCancel: XCUIElement { element(UITestIdentifiers.EditList.coOwnerCancel) }
    var coOwnerRow: XCUIElement { element(UITestIdentifiers.EditList.coOwnerRow) }
    var fixedRecipient: XCUIElement { element(UITestIdentifiers.EditList.fixedRecipient) }
    var fixedYear: XCUIElement { element(UITestIdentifiers.EditList.fixedYear) }
    var visibilityPrivate: XCUIElement { element(UITestIdentifiers.EditList.visibilityPrivate) }
    var visibilityPublic: XCUIElement { element(UITestIdentifiers.EditList.visibilityPublic) }
    func visibilityRow(_ name: String) -> XCUIElement { element("\(UITestIdentifiers.EditList.visibilityPrefix).\(name)") }
    var banner: XCUIElement { element(UITestIdentifiers.EditList.banner) }
    var bannerRetry: XCUIElement { element(UITestIdentifiers.EditList.bannerRetry) }
    var bannerDismiss: XCUIElement { element(UITestIdentifiers.EditList.bannerDismiss) }
    /// An alert button is exposed twice with the same identifier (wrapper and button): take the first.
    var discardConfirm: XCUIElement { element(UITestIdentifiers.EditList.discardConfirm).firstMatch }
    var discardKeepEditing: XCUIElement { element(UITestIdentifiers.EditList.discardKeepEditing).firstMatch }

    /// The text of a field (its value; an error is part of it, spec 04 section 8).
    func text(of field: XCUIElement) -> String { (field.value as? String) ?? "" }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 10) -> Bool { nameField.waitForExistence(timeout: timeout) }

    @discardableResult
    func waitUntilGone(timeout: TimeInterval = 15) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: gone, object: nameField)], timeout: timeout
        ) == .completed
    }

    @discardableResult
    func waitUntilGone(_ target: XCUIElement, timeout: TimeInterval = 15) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: gone, object: target)], timeout: timeout
        ) == .completed
    }

    /// Scrolls until `target` can be tapped.
    func reveal(_ target: XCUIElement, maxSwipes: Int = 5) {
        var swipes = 0
        while !target.isHittable, swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
    }

    /// Focuses a field with the caret at its end.
    func focusAtEnd(_ field: XCUIElement) {
        reveal(field)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()
    }
}
