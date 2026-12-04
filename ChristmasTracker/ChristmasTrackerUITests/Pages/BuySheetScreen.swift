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
    /// contract): Try Again after a server error, Check Item and Record Again after a lost response.
    var tryAgain: XCUIElement { app.buttons["Try Again"].firstMatch }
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
    func typeCost(_ text: String) {
        cost.tap()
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
