//
//  ListDetailPurchaseLargeTextUITests.swift
//  ChristmasTrackerUITests
//
//  POLISH2-1 (R2, mock lane; run per class with `--only ListDetailPurchaseLargeTextUITests`): the quick Record
//  purchase sheet at accessibility 5 (system content size, so the sheet scales). The buttons Record purchase and
//  Cancel are the last items of the scroll content, so with the keyboard up the focused Total cost field and its inline
//  error are fully visible and do not sit under the buttons. At the default size the bar stays pinned.
//
//  Keyboard note: the assertions are made with the keyboard up when the simulator shows one. When it does not
//  (`app.keyboards.count == 0` after focusing: a hardware keyboard is attached), the test still runs every step and
//  asserts the same geometry (hittable field and error, no overlap with the buttons) without the keyboard, and the
//  fallback is recorded in `keyboardFallbackNote` and in the failure messages.
//

import XCTest

final class ListDetailPurchaseLargeTextUITests: ListDetailUITestCase {

    private let openItem = "mock-item-child-3"

    @MainActor
    private func openSheet(dynamicType: String?) -> (BuySheetScreen, XCUIApplication) {
        let (_, detail) = openList("mock-list-child", dynamicType: dynamicType)
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 20), "the item rows did not appear")
        return (openBuySheet(detail, item: openItem), detail.app)
    }

    /// The union of the Record purchase and Cancel frames.
    @MainActor
    private func buttonsFrame(_ sheet: BuySheetScreen) -> CGRect {
        sheet.submit.frame.union(sheet.cancel.frame)
    }

    /// Records which assertion level was used when the simulator shows no software keyboard.
    @MainActor
    private func keyboardFallbackNote(_ app: XCUIApplication) -> String {
        app.keyboards.count == 0 ? " (no software keyboard in the simulator: asserted without it)" : ""
    }

    @MainActor
    func testPOLISH2_1_accessibility5_costAndErrorAreVisibleAboveTheButtonsWithTheKeyboardUp() throws {
        let (sheet, app) = openSheet(dynamicType: "accessibility5")

        // The field takes focus directly (no swipe loop: the buttons are not pinned over it any more).
        XCTAssertTrue(sheet.cost.isHittable, "buy.cost is not reachable at accessibility 5")
        sheet.cost.tap()
        if app.keyboards.count == 0 { sheet.cost.tap() }   // one re-tap to try to show the software keyboard
        sheet.cost.typeText("abc")
        let note = keyboardFallbackNote(app)
        let branch = app.keyboards.count > 0 ? "keyboard-up assertions RAN" : "NO keyboard: fallback geometry only"
        let summary = "POLISH2-1 keyboards.count=\(app.keyboards.count) branch=\(branch)"
        NSLog("%@", summary)
        XCTContext.runActivity(named: summary) { activity in
            let attachment = XCTAttachment(string: summary)
            attachment.lifetime = .keepAlways
            activity.add(attachment)
        }

        // Reveal the inline error the way LST-25 does: tap the (still tappable) invalid submit button.
        if !sheet.submit.isHittable {
            XCTAssertTrue(scrollUntilHittable(sheet.submit, in: app, maxSwipes: 4), "buy.submit is not reachable by scrolling")
        }
        sheet.submit.tap()
        XCTAssertTrue(sheet.costError.waitForExistence(timeout: 10), "buy.cost.error did not appear after the tap\(note)")

        // With the keyboard up (when shown), the field and its error are on screen and clear of the buttons.
        XCTAssertTrue(sheet.cost.isHittable, "buy.cost is not hittable with the error shown\(note)")
        XCTAssertTrue(sheet.costError.isHittable, "buy.cost.error is not hittable\(note)")
        let buttons = buttonsFrame(sheet)
        XCTAssertFalse(
            sheet.cost.frame.intersects(buttons), "buy.cost \(sheet.cost.frame) overlaps the buttons \(buttons)\(note)"
        )
        XCTAssertFalse(
            sheet.costError.frame.intersects(buttons),
            "buy.cost.error \(sheet.costError.frame) overlaps the buttons \(buttons)\(note)"
        )
        if app.keyboards.count > 0 {
            let keyboard = app.keyboards.firstMatch.frame
            XCTAssertLessThanOrEqual(sheet.cost.frame.maxY, keyboard.minY, "buy.cost is under the keyboard")
            XCTAssertLessThanOrEqual(sheet.costError.frame.maxY, keyboard.minY, "buy.cost.error is under the keyboard")
        }
    }

    // MARK: - POLISH3-2 (R8): the cost row stacks at accessibility sizes

    @MainActor
    func testPOLISH3_2_accessibility5_sevenDigitCostIsFullyVisibleInAFullWidthField() throws {
        let (sheet, app) = openSheet(dynamicType: "accessibility5")

        XCTAssertTrue(sheet.cost.isHittable, "buy.cost is not reachable at accessibility 5")
        sheet.cost.tap()
        if app.keyboards.count == 0 { sheet.cost.tap() }
        sheet.cost.typeText("1000000")
        let note = keyboardFallbackNote(app)

        // The full text reads back (not truncated), then the largest two-decimal amount as well.
        XCTAssertEqual(sheet.cost.value as? String, "1000000", "buy.cost does not read back the full amount\(note)")

        // Harness limit: the sheet content width is taken from the buy.sheet element's frame (the content has
        // horizontal padding, so 60 percent of the sheet width is a conservative floor for a full-width field).
        let sheetWidth = sheet.sheet.frame.width
        XCTAssertGreaterThan(sheetWidth, 0, "buy.sheet has no frame")
        XCTAssertGreaterThanOrEqual(
            sheet.cost.frame.width, sheetWidth * 0.6,
            "buy.cost width \(sheet.cost.frame.width) is under 60% of the sheet width \(sheetWidth)\(note)"
        )
        XCTAssertTrue(sheet.cost.isHittable, "buy.cost is not hittable with the keyboard up\(note)")

        sheet.cost.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 7))
        sheet.cost.typeText("999999.99")
        XCTAssertEqual(sheet.cost.value as? String, "999999.99", "buy.cost does not read back 999999.99\(note)")
        XCTAssertGreaterThanOrEqual(sheet.cost.frame.width, sheetWidth * 0.6, "buy.cost narrowed after retyping\(note)")
    }

    @MainActor
    func testPOLISH3_2_accessibility5_labelIsAboveTheField() throws {
        let (sheet, _) = openSheet(dynamicType: "accessibility5")
        // The "Total cost" label is found as a static text (measured), so its frame is compared to the field's.
        let sheetWidth = sheet.sheet.frame.width
        XCTAssertGreaterThanOrEqual(sheet.cost.frame.width, sheetWidth * 0.6, "buy.cost is not full width")
        let label = sheet.app.staticTexts["Total cost"].firstMatch
        XCTAssertTrue(label.exists, "the Total cost label is not in the accessibility tree")
        XCTAssertLessThanOrEqual(label.frame.maxY, sheet.cost.frame.minY, "the label is not above the field")
    }

    @MainActor
    func testPOLISH3_2_defaultSize_labelAndFieldShareOneLine() throws {
        let (sheet, _) = openSheet(dynamicType: nil)
        // The label is queried as a static text; the field's height and leading edge back it up as "one line".
        let label = sheet.app.staticTexts["Total cost"].firstMatch
        if label.exists {
            // The field is centred in the row, so its minY can sit a couple of points above the label's minY;
            // "one line" is asserted as the label's vertical centre lying inside the field's vertical extent.
            XCTAssertTrue(
                (sheet.cost.frame.minY...sheet.cost.frame.maxY).contains(label.frame.midY),
                "the label \(label.frame) is not on the field's line \(sheet.cost.frame)"
            )
        }
        XCTAssertLessThanOrEqual(sheet.cost.frame.height, 60, "the cost row is more than one line at the default size")
        XCTAssertGreaterThan(
            sheet.cost.frame.minX, sheet.sheet.frame.minX + sheet.sheet.frame.width * 0.2,
            "the field starts at the leading edge: the label is not on its line"
        )
    }

    @MainActor
    func testPOLISH2_1_accessibility5_buttonsScrollWithTheForm() throws {
        let (sheet, _) = openSheet(dynamicType: "accessibility5")
        let before = sheet.cancel.frame
        sheet.sheet.swipeUp()
        // In the scroll content the buttons move when the content scrolls (pinned buttons would not).
        XCTAssertNotEqual(sheet.cancel.frame, before, "buy.cancel did not move with the scroll content: it is still pinned")
    }

    @MainActor
    func testPOLISH2_1_defaultSize_buttonsStayPinnedBelowTheCostField() throws {
        let (sheet, app) = openSheet(dynamicType: nil)
        sheet.typeCost("abc")
        sheet.submit.tap()
        XCTAssertTrue(sheet.costError.waitForExistence(timeout: 10), "buy.cost.error did not appear after the tap")
        let submitBefore = sheet.submit.frame
        let cancelBefore = sheet.cancel.frame
        sheet.sheet.swipeUp()
        XCTAssertEqual(sheet.submit.frame, submitBefore, "buy.submit moved when the sheet content was swiped: not pinned")
        XCTAssertEqual(sheet.cancel.frame, cancelBefore, "buy.cancel moved when the sheet content was swiped: not pinned")
        XCTAssertLessThanOrEqual(sheet.cost.frame.maxY, sheet.submit.frame.minY, "buy.cost is not above buy.submit")
        XCTAssertTrue(app.buttons["buy.submit"].exists, "buy.submit is missing")
    }
}
