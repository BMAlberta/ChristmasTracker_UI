//
//  BuySheetScreen.swift
//  ChristmasTrackerUITests
//
//  LST1-8: the quick record-purchase sheet of the list screen (spec 02 section 8). Elements are found by
//  accessibility identifier; the words (primary title, step titles) are asserted by the tests.
//

import XCTest

@MainActor
struct BuySheetScreen {
    let app: XCUIApplication

    private func element(_ identifier: String) -> XCUIElement {
        app.descendants(matching: .any)[identifier]
    }

    var sheet: XCUIElement { element(UITestIdentifiers.Buy.sheet) }
    /// The stepper's buttons carry the identifier `buy.quantity` with `-Increment` and `-Decrement` appended, and
    /// the quantity as their accessibility value.
    var quantity: XCUIElement { app.buttons[UITestIdentifiers.Buy.quantity + "-Increment"] }
    var quantityDecrement: XCUIElement { app.buttons[UITestIdentifiers.Buy.quantity + "-Decrement"] }
    var quantityValue: String? { quantity.value as? String }
    var cost: XCUIElement { app.textFields[UITestIdentifiers.Buy.cost] }
    /// POLISH4-1: the Done button above the keyboard (exists only while the keyboard toolbar is up).
    var keyboardDone: XCUIElement { app.buttons[UITestIdentifiers.Buy.keyboardDone] }
    /// POLISH1-5 (B3): the inline cost error; its label is the error text.
    var costError: XCUIElement { element(UITestIdentifiers.Buy.costError) }
    var more: XCUIElement { element(UITestIdentifiers.Buy.more) }
    var submit: XCUIElement { app.buttons[UITestIdentifiers.Buy.submit] }
    var cancel: XCUIElement { app.buttons[UITestIdentifiers.Buy.cancel] }
    var note: XCUIElement { element(UITestIdentifiers.Buy.note) }
    var banner: XCUIElement { element(UITestIdentifiers.Buy.banner) }
    var warnTitle: XCUIElement { element(UITestIdentifiers.Buy.warnTitle) }
    var warnBlocks: XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: UITestIdentifiers.Buy.warnBlock)
    }
    var warnConfirm: XCUIElement { app.buttons[UITestIdentifiers.Buy.warnConfirm] }
    var warnChange: XCUIElement { app.buttons[UITestIdentifiers.Buy.warnChange] }
    var store: XCUIElement { app.textFields[UITestIdentifiers.Buy.store] }
    var toast: XCUIElement { element(UITestIdentifiers.Buy.toast) }
    /// LST1-9: the actions of the in-sheet banner (the banner's buttons have no identifiers; their words are the
    /// contract): Retry after a server error (POLISH5 F5), Check Item and Record Again after a lost response.
    var retry: XCUIElement { app.buttons["Retry"].firstMatch }
    /// The old wording; no purchase banner shows it any more.
    var oldTryAgain: XCUIElement { app.buttons["Try Again"].firstMatch }
    var checkItem: XCUIElement { app.buttons["Check Item"].firstMatch }
    var recordAgain: XCUIElement { app.buttons["Record Again"].firstMatch }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 15) -> Bool {
        cost.waitForExistence(timeout: timeout)
    }

    @discardableResult
    func waitUntilGone(_ element: XCUIElement, timeout: TimeInterval = 15) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: gone, object: element)], timeout: timeout
        ) == .completed
    }

    /// Types the total cost into the cost field.
    ///
    /// At accessibility5 the sheet is taller than its visible area: the pinned bottom bar (Record purchase, Cancel) sits
    /// over the cost field until the sheet is scrolled. `isHittable` still answers true there, but a tap on the field's
    /// centre does not give it keyboard focus (ui-test-speed-b triage A). So the sheet is scrolled, a bounded number of
    /// swipes, until the field is above the bar (at the default size it is at once, so nothing moves).
    func typeCost(_ text: String) {
        var swipes = 0
        while cost.frame.maxY > submit.frame.minY, swipes < 4 {
            sheet.swipeUp()
            swipes += 1
        }
        XCTAssertLessThanOrEqual(
            cost.frame.maxY, submit.frame.minY, "buy.cost is still under the bottom bar after \(swipes) swipes"
        )
        cost.tap()
        cost.typeText(text)
    }

    /// POLISH1-5: replaces what is in the cost field with `text` (deletes the current value first).
    func replaceCost(_ text: String) {
        // A tap on the field's centre can put the caret before the text, where delete removes nothing (seen in the
        // LST-25 run: "abc1,234.50"). A tap near the trailing edge puts the caret at the end.
        cost.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()
        let current = (cost.value as? String) ?? ""
        let deletes = String(repeating: XCUIKeyboardKey.delete.rawValue, count: max(current.count, 1) + 2)
        cost.typeText(deletes)
        cost.typeText(text)
    }

    /// Taps the stepper's decrement button.
    func decreaseQuantity() {
        quantityDecrement.tap()
    }

    /// Taps the stepper's increment button `times` times.
    func increaseQuantity(times: Int = 1) {
        for _ in 0..<times {
            quantity.tap()
        }
    }
}
