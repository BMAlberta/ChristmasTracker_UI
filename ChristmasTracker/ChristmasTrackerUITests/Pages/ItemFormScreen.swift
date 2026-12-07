//
//  ItemFormScreen.swift
//  ChristmasTrackerUITests
//
//  FRM1-5: page helper for the Add item and Edit item sheets (spec 04 section 5). Elements are found by identifier
//  (`UITestIdentifiers.ItemAdd`, `.ItemEdit`, `.ItemForm`); the words are asserted by the tests. A field's value carries
//  its error when one shows (spec 04 section 8), so the error line is read from the value, not from a static text.
//

import XCTest

@MainActor
struct ItemFormScreen {

    enum Kind {
        case add
        case edit
    }

    let app: XCUIApplication
    let kind: Kind

    private func element(_ identifier: String) -> XCUIElement { app.descendants(matching: .any)[identifier] }

    private func pick(add: String, edit: String) -> XCUIElement { element(kind == .add ? add : edit) }

    // MARK: Elements

    var nameField: XCUIElement { pick(add: UITestIdentifiers.ItemAdd.nameField, edit: UITestIdentifiers.ItemEdit.nameField) }
    var descriptionField: XCUIElement {
        pick(add: UITestIdentifiers.ItemAdd.descriptionField, edit: UITestIdentifiers.ItemEdit.descriptionField)
    }
    var urlField: XCUIElement { pick(add: UITestIdentifiers.ItemAdd.urlField, edit: UITestIdentifiers.ItemEdit.urlField) }
    var imageUrlField: XCUIElement {
        pick(add: UITestIdentifiers.ItemAdd.imageUrlField, edit: UITestIdentifiers.ItemEdit.imageUrlField)
    }
    var priceField: XCUIElement { pick(add: UITestIdentifiers.ItemAdd.priceField, edit: UITestIdentifiers.ItemEdit.priceField) }
    var sentence: XCUIElement { pick(add: UITestIdentifiers.ItemAdd.sentence, edit: UITestIdentifiers.ItemEdit.sentence) }
    /// The action bar button: "Add item" and friends on Add, "Save changes" on Edit.
    var actionButton: XCUIElement {
        pick(add: UITestIdentifiers.ItemAdd.addButton, edit: UITestIdentifiers.ItemEdit.saveButton)
    }
    /// The close circle.
    var closeButton: XCUIElement {
        pick(add: UITestIdentifiers.ItemAdd.cancelButton, edit: UITestIdentifiers.ItemEdit.cancelButton)
    }
    var banner: XCUIElement { pick(add: UITestIdentifiers.ItemAdd.banner, edit: UITestIdentifiers.ItemEdit.banner) }
    var bannerRetry: XCUIElement {
        pick(add: UITestIdentifiers.ItemAdd.bannerRetry, edit: UITestIdentifiers.ItemEdit.bannerRetry)
    }
    var bannerDismiss: XCUIElement {
        pick(add: UITestIdentifiers.ItemAdd.bannerDismiss, edit: UITestIdentifiers.ItemEdit.bannerDismiss)
    }

    /// The stepper's buttons carry the identifier with `-Increment` and `-Decrement` appended.
    var quantityIncrement: XCUIElement {
        let id = kind == .add ? UITestIdentifiers.ItemAdd.quantity : UITestIdentifiers.ItemEdit.quantity
        return app.buttons[id + "-Increment"]
    }
    var quantityDecrement: XCUIElement {
        let id = kind == .add ? UITestIdentifiers.ItemAdd.quantity : UITestIdentifiers.ItemEdit.quantity
        return app.buttons[id + "-Decrement"]
    }

    var prioritySegmented: XCUIElement { element(UITestIdentifiers.ItemForm.prioritySegmented) }
    /// The priority as VoiceOver speaks it ("Medium priority, 4"): the line under the control is hidden from
    /// accessibility so the phrase is said once, so the value of the segmented control is what is read.
    var priorityValue: XCUIElement { prioritySegmented }
    var prioritySpoken: String { (prioritySegmented.value as? String) ?? "" }
    func prioritySegment(_ word: String) -> XCUIElement { prioritySegmented.buttons[word] }
    var imageStatus: XCUIElement { element(UITestIdentifiers.ItemForm.imageStatus) }
    var findPicture: XCUIElement { element(UITestIdentifiers.ItemForm.findPicture) }
    var imageLinkToggle: XCUIElement { element(UITestIdentifiers.ItemForm.imageLinkToggle) }
    var purchaseToggle: XCUIElement { element(UITestIdentifiers.ItemForm.purchaseToggle) }
    var purchaseSummary: XCUIElement { element(UITestIdentifiers.ItemForm.purchaseSummary) }
    var keyboardDone: XCUIElement { app.buttons[UITestIdentifiers.Buy.keyboardDone] }
    /// An alert button is exposed twice with the same identifier (wrapper and button): take the first.
    var discardConfirm: XCUIElement { element(UITestIdentifiers.EditList.discardConfirm).firstMatch }
    var discardKeepEditing: XCUIElement { element(UITestIdentifiers.EditList.discardKeepEditing).firstMatch }

    // MARK: Reading

    /// The text of a field (its value; an error is part of it).
    func text(of field: XCUIElement) -> String { (field.value as? String) ?? "" }

    /// The words of an element with every non-breaking space turned into an ordinary one.
    func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    var switchIsOn: Bool { (purchaseToggle.value as? String) == "1" }

    // MARK: Waiting

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 15) -> Bool { nameField.waitForExistence(timeout: timeout) }

    @discardableResult
    func waitUntilGone(timeout: TimeInterval = 15) -> Bool { waitUntilGone(nameField, timeout: timeout) }

    @discardableResult
    func waitUntilGone(_ target: XCUIElement, timeout: TimeInterval = 15) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: gone, object: target)], timeout: timeout
        ) == .completed
    }

    /// Waits (event, no sleep) until the element's label contains `text`.
    @discardableResult
    func waitForLabel(_ target: XCUIElement, containing text: String, timeout: TimeInterval = 15) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@", text)
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: predicate, object: target)], timeout: timeout
        ) == .completed
    }

    // MARK: Acting

    /// Scrolls until `target` can be tapped. The keyboard hides the lower fields and swallows the swipe, so it is
    /// dropped first (Done); the scroll goes down or up depending on which side of the window the field is on.
    func reveal(_ target: XCUIElement, maxSwipes: Int = 8) {
        var swipes = 0
        while !target.isHittable, swipes < maxSwipes {
            if keyboardDone.exists { keyboardDone.tap() }
            if target.frame.midY < app.frame.midY { app.swipeDown() } else { app.swipeUp() }
            swipes += 1
        }
    }

    /// Focuses a field with the caret at its end (a tap on the middle of a text puts the caret there). A field that has
    /// focus is left first with the keyboard's Done, so moving on blurs it the way a person leaving it does.
    func focusAtEnd(_ field: XCUIElement) {
        if keyboardDone.exists { keyboardDone.tap() }
        reveal(field)
        field.coordinate(withNormalizedOffset: CGVector(dx: 0.99, dy: 0.5)).tap()
    }

    /// Types `text` at the end of what the field holds.
    func type(_ text: String, into field: XCUIElement) {
        focusAtEnd(field)
        field.typeText(text)
    }

    /// Deletes the whole text of a field whose value holds no error line (no select-all gesture: it is flaky).
    func clear(_ field: XCUIElement) {
        focusAtEnd(field)
        let count = text(of: field).count
        field.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: count))
    }

    /// Fills the two required fields.
    func fillRequired(name: String, description: String) {
        type(name, into: nameField)
        type(description, into: descriptionField)
    }

    /// Opens the image link disclosure when it is closed.
    func openImageLink() {
        reveal(imageLinkToggle)
        if !imageUrlField.exists { imageLinkToggle.tap() }
    }
}
