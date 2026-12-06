//
//  ListDetailPurchaseScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9: the SCREENSHOT PACK of the quick record-purchase sheet (see `ListDetailScreenshotPackCase`; NOT a
//  regression test, skipped in Full, run only in the Screenshots plan). Scenarios, each in four modes: the sheet
//  empty, with a typed cost (POLISH2-2: abc, 1000000, valid), with the over-purchase note, the budget-check step, the confirm in flight, the error
//  banner and the toast. The in-flight shot is best effort: the mock answers at once, so the shot may already show
//  the sheet closed or the toast.
//  Names: `listDetailPurchase-<scenario>-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
//

import XCTest

final class ListDetailPurchaseScreenshotPackUITests: ListDetailScreenshotPackCase {

    private let pack = "listDetailPurchase"
    private let openItem = "mock-item-child-3"      // Building Blocks, 1 wanted
    private let partialItem = "mock-item-child-2"   // Picture Book, 3 wanted, 1 bought

    @MainActor
    private func reachSheet(fixture: String = "standard", item: String, mode: Mode) -> (ListDetailScreen, BuySheetScreen) {
        let detail = open("mock-list-child", fixture: fixture, mode: mode)
        XCTAssertTrue(detail.row(id: item).waitForExistence(timeout: 15))
        return (detail, openBuySheet(detail, item: item))
    }

    @MainActor
    func testScreenshotPack_sheetEmpty() {
        capture(pack: pack, scenario: "sheetEmpty") { mode in
            let (detail, _) = reachSheet(item: openItem, mode: mode)
            return detail.app
        }
    }

    /// POLISH2-2 (R1): three frames per mode instead of five copies of a valid "20": (01) "abc" with the inline error
    /// "Enter an amount like 24.99" and the button label "Enter the total cost", (02) "1000000" with "Enter an amount
    /// under $1,000,000" and the same label, (03) a valid amount. The app shows the error only after a tap on the
    /// disabled-looking submit button (LST-25), so the pack taps it once after typing "abc"; the too-large amount
    /// keeps the error already revealed. At accessibility5 the buttons are the last items of the scroll content, so the
    /// sheet is scrolled to reach the button for the tap and scrolled back so the field and the error are on screen.
    @MainActor
    func testScreenshotPack_typedCost() {
        for mode in Self.modes {
            let (detail, sheet) = reachSheet(item: openItem, mode: mode)
            func shot(_ n: Int) {
                attach(detail.app.screenshot(), name: "\(pack)-typedCost-\(mode.name)-\(String(format: "%02d", n))")
            }
            sheet.typeCost("abc")
            for _ in 0..<4 where !sheet.submit.isHittable { sheet.sheet.swipeUp() }
            sheet.submit.tap()
            XCTAssertTrue(sheet.costError.waitForExistence(timeout: 10), "typedCost \(mode.name): no inline error for abc")
            showCostAndError(sheet)
            shot(1)
            scrollToCost(sheet)
            sheet.replaceCost("1000000")
            XCTAssertTrue(sheet.costError.waitForExistence(timeout: 10), "typedCost \(mode.name): no error for 1000000")
            showCostAndError(sheet)
            shot(2)
            scrollToCost(sheet)
            sheet.replaceCost("20")
            showCostAndError(sheet)
            shot(3)
            // POLISH4-1 (R10): a frame with the keyboard up (Done above the pad), then, after Done, a frame with the
            // buttons in view (at accessibility5 they are the end of the scroll content, so the sheet is scrolled).
            if detail.app.keyboards.count > 0 {
                XCTAssertTrue(sheet.keyboardDone.waitForExistence(timeout: 5), "typedCost \(mode.name): no Done button")
                shot(4)
                sheet.keyboardDone.tap()
                XCTAssertTrue(sheet.waitUntilGone(detail.app.keyboards.firstMatch, timeout: 10), "typedCost \(mode.name): keyboard still up after Done")
                for _ in 0..<4 where !sheet.submit.isHittable { sheet.sheet.swipeUp() }
                shot(5)
            } else {
                NSLog("POLISH4-1 typedCost %@: no software keyboard, frames 04 and 05 not captured", mode.name)
            }
            detail.app.terminate()
        }
    }

    /// Scrolls the sheet back (bounded) until the cost field is on screen, so the shot shows the field and its error.
    @MainActor
    private func showCostAndError(_ sheet: BuySheetScreen) {
        for _ in 0..<4 where !sheet.cost.isHittable { sheet.sheet.swipeDown() }
        // Known limit: at accessibility5 with the keyboard up the field and error show but the button label is under
        // the keyboard. Three ways of dismissing the keyboard for the shot (tap on the title, drag down, scroll) did
        // not work (POLISH2-2 report), so the best frame (field and error) is kept.
    }

    /// Scrolls the sheet (bounded) until the cost field can be tapped again.
    @MainActor
    private func scrollToCost(_ sheet: BuySheetScreen) {
        for _ in 0..<6 where !sheet.cost.isHittable { sheet.sheet.swipeDown() }
    }

    @MainActor
    func testScreenshotPack_overPurchaseNote() {
        capture(pack: pack, scenario: "overPurchaseNote") { mode in
            let (detail, sheet) = reachSheet(item: partialItem, mode: mode)
            sheet.increaseQuantity()
            sheet.typeCost("30")
            return detail.app
        }
    }

    @MainActor
    func testScreenshotPack_budgetCheck() {
        capture(pack: pack, scenario: "budgetCheck") { mode in
            let (detail, sheet) = reachSheet(item: openItem, mode: mode)
            sheet.typeCost("75")
            sheet.submit.tap()
            XCTAssertTrue(sheet.warnConfirm.waitForExistence(timeout: 15))
            return detail.app
        }
    }

    @MainActor
    func testScreenshotPack_confirmInFlight() {
        capture(pack: pack, scenario: "confirmInFlight") { mode in
            let (detail, sheet) = reachSheet(item: openItem, mode: mode)
            sheet.typeCost("75")
            sheet.submit.tap()
            XCTAssertTrue(sheet.warnConfirm.waitForExistence(timeout: 15))
            sheet.warnConfirm.tap()
            return detail.app
        }
    }

    @MainActor
    func testScreenshotPack_errorBanner() {
        capture(pack: pack, scenario: "errorBanner") { mode in
            let (detail, sheet) = reachSheet(fixture: "purchaseError", item: openItem, mode: mode)
            sheet.typeCost("20")
            sheet.submit.tap()
            XCTAssertTrue(sheet.banner.waitForExistence(timeout: 15))
            return detail.app
        }
    }

    /// POLISH5-4 (F8): ONE frame per mode, taken at the toast's settled state. The toast lives about two seconds, so the
    /// generic loop (a shot, then swipes and more shots) caught it mid-fade in frame 02 and gone in frame 06. Here the
    /// pack waits for the toast to exist (an expectation, no sleep; animations are off in the UI test launch, so it is
    /// at rest when it exists) and shoots at once. No swipe follows; the sheet is checked gone after the shot.
    @MainActor
    func testScreenshotPack_toast() {
        for mode in Self.modes {
            let (detail, sheet) = reachSheet(item: openItem, mode: mode)
            sheet.typeCost("20")
            sheet.submit.tap()
            XCTAssertTrue(sheet.toast.waitForExistence(timeout: 10), "toast \(mode.name): no toast")
            // Shoot at once: every element query costs about a second and the toast lasts about two (the first
            // version of this test queried the sheet and the frame first and lost the toast).
            let shot = detail.app.screenshot()
            attach(shot, name: "\(pack)-toast-\(mode.name)-01")
            XCTAssertFalse(sheet.sheet.exists, "toast \(mode.name): the sheet was still open behind the toast")
            detail.app.terminate()
        }
    }
}
