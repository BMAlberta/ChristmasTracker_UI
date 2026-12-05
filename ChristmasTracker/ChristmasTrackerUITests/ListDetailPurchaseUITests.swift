//
//  ListDetailPurchaseUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-8 (mock lane, runs in Full; run it per class with `--only ListDetailPurchaseUITests`): the quick
//  record-purchase sheet opened by the Buy button of the REAL list detail screen (spec 02 section 8, scenarios
//  LST-16, LST-17 and LST-18). Not pixel based. The mock recorder now moves the mock item after a recorded
//  purchase (counts, status, the caller's own count), so the row label, the stat cells and the groups are
//  asserted by words and position. The mock budget rule: a total above 50 needs the server's confirmation.
//  `mock-list-child` items: Building Blocks (1 wanted, open), Picture Book (3 wanted, 1 bought by Casey). The form
//  starts at what is still open (the model's default), so Picture Book starts at 2.
//

import XCTest

final class ListDetailPurchaseUITests: DashboardUITestCase {

    private let child = "mock-list-child"
    private let openItem = "mock-item-child-3"        // Building Blocks, 1 wanted, none bought
    private let partialItem = "mock-item-child-2"     // Picture Book, 3 wanted, 1 bought by someone else
    private let toastWords = "Purchase recorded"

    // MARK: Helpers

    @MainActor
    private func openList(fixture: String = "standard") -> ListDetailScreen {
        let home = launchDashboard(fixture: fixture)
        let card = home.card(id: child)
        XCTAssertTrue(home.reveal(card), "the card of \(child) is not on the dashboard")
        var swipes = 0
        while card.frame.maxY > home.screenFrame.height - 140, swipes < 8 {
            home.app.swipeUp()
            swipes += 1
        }
        let detail = openListDetail(tapping: card, app: home.app)
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 15), "the item rows did not appear")
        return detail
    }

    /// Opens the sheet for `id` and waits for it.
    @MainActor
    private func openSheet(_ detail: ListDetailScreen, item id: String) -> BuySheetScreen {
        XCTAssertTrue(detail.buy(id: id).waitForExistence(timeout: 10), "\(id) has no Buy button")
        detail.buy(id: id).tap()
        let sheet = BuySheetScreen(app: detail.app)
        XCTAssertTrue(sheet.waitUntilVisible(), "Buy did not open the record purchase sheet")
        return sheet
    }

    /// The state words of a row (its accessibility label).
    @MainActor
    private func rowLabel(_ detail: ListDetailScreen, _ id: String) -> String {
        detail.row(id: id).label
    }

    @MainActor
    private func assertRecorded(_ detail: ListDetailScreen, _ sheet: BuySheetScreen, file: StaticString = #filePath, line: UInt = #line) {
        // The toast is on screen for about two seconds: look for it first, then for the closed sheet.
        XCTAssertTrue(
            sheet.toast.waitForExistence(timeout: 10), "no toast after recording", file: file, line: line
        )
        XCTAssertEqual(sheet.toast.label, toastWords, file: file, line: line)
        XCTAssertTrue(sheet.waitUntilGone(sheet.cost), "the sheet is still shown after recording", file: file, line: line)
        XCTAssertFalse(sheet.banner.exists, "an error banner is shown after a recorded purchase", file: file, line: line)
    }

    // MARK: Open, disabled title, cancel

    @MainActor
    func testBuy_opensTheSheetAndPrimaryIsDisabledUntilACostIsTyped() throws {
        let detail = openList()
        let sheet = openSheet(detail, item: openItem)
        XCTAssertTrue(detail.app.staticTexts["Building Blocks"].exists, "the sheet is not for the tapped item")
        XCTAssertTrue(detail.app.staticTexts["Record purchase"].exists, "the sheet has no title")
        XCTAssertTrue(sheet.submit.exists, "buy.submit is missing")
        XCTAssertEqual(sheet.submit.label, "Enter the total cost")
        // POLISH1-5 (B3): the button stays tappable while the cost is invalid (the tap reveals the error and
        // sends nothing), so its enabled state is no longer asserted; LST-25 pins the tap.
        XCTAssertFalse(sheet.costError.exists, "an error is shown before the field was used")
        XCTAssertTrue(sheet.cancel.exists, "buy.cancel is missing")
        XCTAssertTrue(sheet.quantity.exists, "buy.quantity is missing")
        XCTAssertTrue(sheet.more.exists, "buy.more is missing")

        sheet.typeCost("20")
        XCTAssertEqual(sheet.submit.label, "Record purchase")
        XCTAssertTrue(sheet.submit.isEnabled, "the primary button is still disabled with a cost")
    }

    @MainActor
    func testBuy_moreRevealsTheOptionalFields() throws {
        let detail = openList()
        let sheet = openSheet(detail, item: openItem)
        XCTAssertFalse(sheet.store.exists, "the optional fields are shown before the disclosure is opened")
        sheet.more.tap()
        XCTAssertTrue(sheet.store.waitForExistence(timeout: 10), "Store name did not appear")
        XCTAssertTrue(detail.app.textFields["Confirmation number"].exists, "Confirmation number is missing")
        XCTAssertTrue(detail.app.textFields["Tracking number"].exists, "Tracking number is missing")
        XCTAssertTrue(detail.app.textFields["Notes"].exists || detail.app.textViews["Notes"].exists, "Notes is missing")
    }

    /// LST-25 (POLISH1-5, B3): grouped amounts are valid; a tap on the invalid submit reveals the inline error
    /// and keeps the label; a too-large amount gets its own words.
    @MainActor
    func testLST25_costEntry_groupingIsValidAndTheErrorsAreRevealedByTheTap() throws {
        let detail = openList()
        let sheet = openSheet(detail, item: openItem)
        XCTAssertFalse(sheet.costError.exists, "an error is shown before the field was used")

        sheet.typeCost("1,234.50")
        XCTAssertEqual(sheet.submit.label, "Record purchase", "a grouped amount is not accepted")
        XCTAssertFalse(sheet.costError.exists, "an error is shown for a valid amount")

        sheet.replaceCost("abc")
        XCTAssertEqual(sheet.submit.label, "Enter the total cost")
        sheet.submit.tap()
        XCTAssertTrue(sheet.costError.waitForExistence(timeout: 10), "buy.cost.error did not appear after the tap")
        XCTAssertEqual(sheet.costError.label, "Enter an amount like 24.99")
        XCTAssertEqual(sheet.submit.label, "Enter the total cost", "the label changed when the error was revealed")
        XCTAssertFalse(sheet.toast.exists, "the tap on the invalid button recorded something")
        XCTAssertTrue(sheet.cost.exists, "the sheet closed on the invalid tap")

        sheet.replaceCost("1000000")
        XCTAssertTrue(sheet.costError.waitForExistence(timeout: 10), "buy.cost.error vanished for a too large amount")
        XCTAssertEqual(sheet.costError.label, "Enter an amount under $1,000,000")
        XCTAssertEqual(sheet.submit.label, "Enter the total cost")
    }

    @MainActor
    func testCancel_changesNothing() throws {
        let detail = openList()
        let before = rowLabel(detail, openItem)
        let boughtBefore = detail.statBought.label
        let sheet = openSheet(detail, item: openItem)
        sheet.typeCost("20")
        sheet.cancel.tap()

        XCTAssertTrue(sheet.waitUntilGone(sheet.cost), "Cancel did not close the sheet")
        XCTAssertTrue(detail.root.exists, "the list is not shown after cancelling")
        XCTAssertFalse(sheet.toast.exists, "a toast is shown after cancelling")
        XCTAssertEqual(rowLabel(detail, openItem), before, "cancelling changed the row")
        XCTAssertEqual(detail.statBought.label, boughtBefore, "cancelling changed the BOUGHT cell")
        XCTAssertTrue(detail.buy(id: openItem).exists, "the Buy button is gone after cancelling")
    }

    // MARK: Record

    @MainActor
    func testRecord_closesShowsTheToastAndUpdatesTheRowAndTheCells() throws {
        let detail = openList()
        let rowBefore = rowLabel(detail, openItem)
        XCTAssertTrue(rowBefore.contains("Available"), "the open item does not read Available: \(rowBefore)")
        let boughtBefore = detail.statBought.label
        let byYouBefore = detail.app.descendants(matching: .any)["list.stat.byYou"].label

        let sheet = openSheet(detail, item: openItem)
        sheet.typeCost("20")
        sheet.submit.tap()

        assertRecorded(detail, sheet)
        let row = detail.row(id: openItem)
        let updated = NSPredicate(format: "label CONTAINS %@", "Bought by you")
        expectation(for: updated, evaluatedWith: row)
        waitForExpectations(timeout: 15)
        XCTAssertFalse(rowLabel(detail, openItem).contains("Available"), "the row still reads Available")
        XCTAssertNotEqual(detail.statBought.label, boughtBefore, "the BOUGHT cell did not change: \(boughtBefore)")
        let byYou = detail.app.descendants(matching: .any)["list.stat.byYou"].label
        XCTAssertNotEqual(byYou, byYouBefore, "the BY YOU cell did not change: \(byYouBefore)")
        XCTAssertTrue(byYou.contains("1"), "BY YOU does not count the purchase: \(byYou)")
        XCTAssertFalse(detail.buy(id: openItem).exists, "a bought item keeps its Buy button")
        let bought = detail.app.descendants(matching: .any)[UITestIdentifiers.ListBody.groupPrefix + ".bought"]
        XCTAssertTrue(bought.exists, "no bought group")
        XCTAssertGreaterThan(row.frame.minY, bought.frame.minY, "the item is not under the bought group")
    }

    // MARK: Partial

    @MainActor
    func testRecord_partialQuantityKeepsTheBuyButtonAndTheGroup() throws {
        let detail = openList()
        XCTAssertTrue(rowLabel(detail, partialItem).contains("1 of 3 bought"), rowLabel(detail, partialItem))

        let sheet = openSheet(detail, item: partialItem)
        // The form starts at what is still open (2); the shopper buys one of them.
        XCTAssertEqual(sheet.quantityValue, "2", "the default quantity is not what is still open")
        sheet.decreaseQuantity()
        XCTAssertEqual(sheet.quantityValue, "1")
        sheet.typeCost("15")
        XCTAssertFalse(sheet.note.exists, "the over-purchase note shows for one of two open")
        sheet.submit.tap()

        assertRecorded(detail, sheet)
        let row = detail.row(id: partialItem)
        expectation(for: NSPredicate(format: "label CONTAINS %@", "2 of 3 bought"), evaluatedWith: row)
        waitForExpectations(timeout: 15)
        XCTAssertTrue(detail.buy(id: partialItem).exists, "a partly bought item lost its Buy button")
        let open = detail.app.descendants(matching: .any)[UITestIdentifiers.ListBody.groupPrefix + ".open"]
        let bought = detail.app.descendants(matching: .any)[UITestIdentifiers.ListBody.groupPrefix + ".bought"]
        XCTAssertTrue(open.exists, "no STILL TO BUY group")
        XCTAssertGreaterThan(row.frame.minY, open.frame.minY, "the item left STILL TO BUY (above it)")
        if bought.exists {
            XCTAssertLessThan(row.frame.minY, bought.frame.minY, "the item moved under the bought group")
        }
    }

    // MARK: Over-purchase note

    @MainActor
    func testQuantityAboveWhatIsOpen_showsTheInlineNoteAndStillRecords() throws {
        let detail = openList()
        let sheet = openSheet(detail, item: partialItem)
        XCTAssertEqual(sheet.quantityValue, "2", "the default quantity is not what is still open")
        XCTAssertFalse(sheet.note.exists, "the note shows at the default quantity")
        sheet.increaseQuantity()
        XCTAssertTrue(sheet.note.waitForExistence(timeout: 10), "no over-purchase note for 3 of 2 open")
        XCTAssertEqual(sheet.note.label, "That's more than the 2 still open. You can still record it.")
        XCTAssertEqual(sheet.quantityValue, "3", "the stepper value is not announced as 3")

        sheet.typeCost("30")
        XCTAssertTrue(sheet.submit.isEnabled, "the note blocks recording")
        sheet.submit.tap()

        XCTAssertFalse(detail.app.buttons["Continue Anyway"].exists, "the old over-purchase dialog is shown")
        XCTAssertFalse(detail.app.alerts.firstMatch.exists, "a dialog is shown")
        assertRecorded(detail, sheet)
    }

    // MARK: Budget check

    @MainActor
    func testOverBudget_showsTheCheckStepChangeKeepsValuesAndRecordAnywayRecords() throws {
        let detail = openList()
        let sheet = openSheet(detail, item: openItem)
        sheet.typeCost("75")
        sheet.submit.tap()

        XCTAssertTrue(sheet.warnConfirm.waitForExistence(timeout: 15), "no Record anyway after an over-budget submit")
        XCTAssertEqual(sheet.warnConfirm.label, "Record anyway")
        XCTAssertEqual(sheet.warnChange.label, "Change the amount")
        XCTAssertTrue(sheet.warnTitle.exists, "no Check your budget title")
        XCTAssertEqual(sheet.warnTitle.label, "Check your budget")
        XCTAssertGreaterThanOrEqual(sheet.warnBlocks.count, 1, "no alert panel")
        XCTAssertTrue(sheet.warnBlocks.firstMatch.label.contains("over budget for"), sheet.warnBlocks.firstMatch.label)
        XCTAssertFalse(sheet.toast.exists, "a toast is shown before anything is recorded")
        XCTAssertTrue(detail.buy(id: openItem).exists, "something was recorded before Record anyway")

        sheet.warnChange.tap()
        XCTAssertTrue(sheet.cost.waitForExistence(timeout: 10), "Change the amount did not return to the form")
        XCTAssertEqual(sheet.cost.value as? String, "75", "the typed cost was not kept")
        XCTAssertFalse(sheet.warnConfirm.exists, "the budget step is still shown")

        sheet.submit.tap()
        XCTAssertTrue(sheet.warnConfirm.waitForExistence(timeout: 15), "the second submit did not ask again")
        sheet.warnConfirm.tap()
        assertRecorded(detail, sheet)
        expectation(for: NSPredicate(format: "label CONTAINS %@", "Bought by you"), evaluatedWith: detail.row(id: openItem))
        waitForExpectations(timeout: 15)
    }

    // MARK: Error

    @MainActor
    func testError_showsTheBannerInTheSheetAndNoToast() throws {
        let detail = openList(fixture: "purchaseError")
        let sheet = openSheet(detail, item: openItem)
        sheet.typeCost("20")
        sheet.submit.tap()

        XCTAssertTrue(sheet.banner.waitForExistence(timeout: 15), "no error banner in the sheet")
        XCTAssertTrue(sheet.cost.exists, "the sheet closed on an error")
        XCTAssertFalse(sheet.toast.exists, "an error is shown as a toast")
        XCTAssertTrue(detail.buy(id: openItem).exists, "the failed purchase changed the item")
        XCTAssertEqual(sheet.cost.value as? String, "20", "the typed cost was not kept after the error")
    }
}
