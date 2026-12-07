//
//  AddItemPurchaseSheetScreen.swift
//  ChristmasTrackerUITests
//
//  FRM1-5: the Record purchase sheet that opens after Add item creates an item with "I already bought this" on (spec 04
//  section 6). That sheet is the shipped `RecordPurchaseView` form; it has NO accessibility identifiers, so it is found
//  by its words: the navigation title "Record Purchase", the "Total cost" field and the Cancel button. (The quick
//  sheet of the list screen, `buy.sheet`, is a different screen.)
//

import XCTest

@MainActor
struct AddItemPurchaseSheetScreen {
    let app: XCUIApplication

    var title: XCUIElement { app.navigationBars["Record Purchase"] }
    var totalCost: XCUIElement { app.textFields["Total cost"] }
    var cancel: XCUIElement { app.buttons["Cancel"].firstMatch }
    /// The quantity row ("Quantity: 2").
    func quantityLabel(_ quantity: Int) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS %@", "Quantity: \(quantity)")).firstMatch
    }

    var totalCostText: String { (totalCost.value as? String) ?? "" }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 20) -> Bool { title.waitForExistence(timeout: timeout) }

    @discardableResult
    func waitUntilGone(timeout: TimeInterval = 15) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: gone, object: title)], timeout: timeout
        ) == .completed
    }
}
