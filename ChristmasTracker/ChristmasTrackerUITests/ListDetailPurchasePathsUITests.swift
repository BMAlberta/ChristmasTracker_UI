//
//  ListDetailPurchasePathsUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9 (mock lane, runs in Full; run it per class with `--only ListDetailPurchasePathsUITests`): the purchase
//  paths `ListDetailPurchaseUITests` (LST1-8) did not cover. The quick sheet of the REAL list screen, not pixels.
//   - Try Again after a server error records (fixture `purchaseError`);
//   - the lost-response path: the mock records the purchase and throws `.unconfirmed` once (item `mock-item-lost-1`
//     of `mock-list-paths`, fixture `listScenarios`): the banner offers Check Item and Record Again, never Try Again;
//   - a total-level warning alone (`mock-list-roomy`: the recipient's limit is roomy, the total limit is 50);
//   - 404 item gone (`mock-item-ghost-1`, which the item mock shows and the purchase access does not know): the sheet
//     closes without a toast or a banner. The mock does not remove the item, so only the silent close is asserted;
//   - the scroll position is kept after recording (`mock-list-long`, 14 open items).
//

import XCTest

final class ListDetailPurchasePathsUITests: ListDetailUITestCase {

    private let child = "mock-list-child"
    private let openItem = "mock-item-child-3"
    private let paths = "mock-list-paths"
    private let toastWords = "Purchase recorded"

    @MainActor
    private func openPaths() -> ListDetailScreen {
        let (_, detail) = openList(paths, fixture: "listScenarios")
        XCTAssertTrue(detail.row(id: "mock-item-lost-1").waitForExistence(timeout: 15), "the item rows did not appear")
        return detail
    }

    @MainActor
    private func submit(_ sheet: BuySheetScreen, cost: String) {
        sheet.typeCost(cost)
        sheet.submit.tap()
    }

    @MainActor
    private func assertRecorded(_ detail: ListDetailScreen, _ sheet: BuySheetScreen, item: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(sheet.toast.waitForExistence(timeout: 10), "no toast after recording", file: file, line: line)
        XCTAssertEqual(sheet.toast.label, toastWords, file: file, line: line)
        XCTAssertTrue(sheet.waitUntilGone(sheet.cost), "the sheet is still shown after recording", file: file, line: line)
        XCTAssertTrue(
            detail.waitForLabel(detail.row(id: item), containing: "Bought by you"),
            "the row does not read Bought by you: \(detail.row(id: item).label)", file: file, line: line
        )
    }

    // MARK: Server error, Try Again

    @MainActor
    func testError_tryAgainInTheSheetBannerRecordsThePurchase() throws {
        let (_, detail) = openList(child, fixture: "purchaseError")
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 15), "the item rows did not appear")
        let sheet = openBuySheet(detail, item: openItem)
        submit(sheet, cost: "20")
        XCTAssertTrue(sheet.banner.waitForExistence(timeout: 15), "no error banner in the sheet")
        XCTAssertTrue(sheet.retry.exists, "a server error has no Retry")
        XCTAssertFalse(sheet.oldTryAgain.exists, "the banner still says Try Again")
        XCTAssertFalse(sheet.toast.exists, "an error is shown as a toast")

        sheet.retry.tap()
        assertRecorded(detail, sheet, item: openItem)
    }

    // MARK: Lost response

    @MainActor
    private func loseTheResponse() -> (ListDetailScreen, BuySheetScreen) {
        let detail = openPaths()
        let sheet = openBuySheet(detail, item: "mock-item-lost-1")
        submit(sheet, cost: "20")
        XCTAssertTrue(sheet.checkItem.waitForExistence(timeout: 15), "no Check Item after a lost response")
        return (detail, sheet)
    }

    @MainActor
    func testLostResponse_bannerOffersCheckItemAndRecordAgainNeverTryAgain() throws {
        let (detail, sheet) = loseTheResponse()
        XCTAssertTrue(sheet.recordAgain.exists, "no Record Again after a lost response")
        XCTAssertFalse(sheet.retry.exists, "a lost response offers Retry")
        XCTAssertFalse(sheet.oldTryAgain.exists, "a lost response offers Try Again")
        XCTAssertTrue(
            detail.element(labelContaining: "confirm whether this purchase was recorded").exists,
            "the unconfirmed message is not shown"
        )
        XCTAssertFalse(sheet.toast.exists, "a lost response shows a toast")
        XCTAssertTrue(sheet.cost.exists, "the sheet closed on a lost response")
    }

    @MainActor
    func testLostResponse_checkItemClosesTheSheetAndTheRowShowsThePurchaseThatWasRecorded() throws {
        let (detail, sheet) = loseTheResponse()
        sheet.checkItem.tap()
        XCTAssertTrue(sheet.waitUntilGone(sheet.cost), "Check Item did not close the sheet")
        XCTAssertTrue(
            detail.waitForLabel(detail.row(id: "mock-item-lost-1"), containing: "Bought by you"),
            "the item was not refreshed: \(detail.row(id: "mock-item-lost-1").label)"
        )
        XCTAssertFalse(sheet.toast.exists, "Check Item shows the recorded toast")
    }

    @MainActor
    func testLostResponse_recordAgainRecordsAndShowsTheToast() throws {
        let (detail, sheet) = loseTheResponse()
        sheet.recordAgain.tap()
        assertRecorded(detail, sheet, item: "mock-item-lost-1")
    }

    // MARK: Total-level warning

    @MainActor
    func testTotalLevelWarning_oneTotalPanelAndNoRecipientPanel() throws {
        let (_, detail) = openList("mock-list-roomy", fixture: "listScenarios")
        XCTAssertTrue(detail.row(id: "mock-item-roomy-1").waitForExistence(timeout: 15), "the item rows did not appear")
        let sheet = openBuySheet(detail, item: "mock-item-roomy-1")
        submit(sheet, cost: "75")

        XCTAssertTrue(sheet.warnConfirm.waitForExistence(timeout: 15), "no Record anyway after an over-total submit")
        XCTAssertEqual(sheet.warnTitle.label, "Check your budget")
        XCTAssertEqual(sheet.warnBlocks.count, 1, "expected one panel: the total level alone")
        let block = plain(sheet.warnBlocks.firstMatch.label)
        XCTAssertTrue(block.contains("over your total budget"), "panel: \(block)")
        XCTAssertFalse(block.contains("over budget for"), "a recipient-level panel: \(block)")
        XCTAssertTrue(block.contains("The limit is $50.00"), "panel: \(block)")
        XCTAssertTrue(block.contains("this purchase is $75.00"), "panel: \(block)")

        sheet.warnConfirm.tap()
        assertRecorded(detail, sheet, item: "mock-item-roomy-1")
    }

    // MARK: 404 item gone

    @MainActor
    func testItemGone_aNotFoundClosesTheSheetWithoutAToastOrABanner() throws {
        let detail = openPaths()
        XCTAssertTrue(detail.row(id: "mock-item-ghost-1").exists, "the ghost item is not on the list")
        let sheet = openBuySheet(detail, item: "mock-item-ghost-1")
        submit(sheet, cost: "20")

        XCTAssertTrue(sheet.waitUntilGone(sheet.cost), "a 404 did not close the sheet")
        XCTAssertFalse(sheet.toast.exists, "a 404 shows the recorded toast")
        XCTAssertFalse(sheet.banner.exists, "a 404 leaves a banner in the sheet")
        XCTAssertFalse(detail.serverErrorMessage.exists, "a 404 shows a server error on the screen")
        XCTAssertFalse(detail.actionRetry.exists, "a 404 offers Retry")
        XCTAssertTrue(detail.root.exists, "the screen is gone after a 404")
        XCTAssertFalse(
            detail.element(labelContaining: "forbidden").exists || detail.element(labelContaining: "permission").exists,
            "a 404 is shown as a permission problem"
        )
    }

    // MARK: Scroll kept

    @MainActor
    func testRecord_keepsTheScrollPosition() throws {
        let (_, detail) = openList("mock-list-long", fixture: "listScenarios")
        XCTAssertTrue(detail.row(id: "mock-item-long-1").waitForExistence(timeout: 15), "the item rows did not appear")
        let target = "mock-item-long-12"
        XCTAssertTrue(
            scrollUntilHittable(detail.buy(id: target), in: detail.app), "the Buy button of \(target) is not reachable"
        )
        XCTAssertFalse(detail.sentence.isHittable, "the screen did not scroll: the header is still on screen")
        // A row above the one that is bought: nothing above it changes, so it must not move.
        let reference = detail.row(id: "mock-item-long-10")
        let before = reference.frame.minY

        let sheet = openBuySheet(detail, item: target)
        submit(sheet, cost: "20")
        assertRecorded(detail, sheet, item: target)

        XCTAssertEqual(reference.frame.minY, before, accuracy: 4, "the list scrolled after the purchase was recorded")
        XCTAssertFalse(detail.sentence.isHittable, "the screen jumped back to the top after recording")
    }
}
