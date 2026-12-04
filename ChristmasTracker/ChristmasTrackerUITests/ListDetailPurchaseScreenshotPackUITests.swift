//
//  ListDetailPurchaseScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9: the SCREENSHOT PACK of the quick record-purchase sheet (see `ListDetailScreenshotPackCase`; NOT a
//  regression test, skipped in Full, run only in the Screenshots plan). Scenarios, each in four modes: the sheet
//  empty, with a typed cost, with the over-purchase note, the budget-check step, the confirm in flight, the error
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

    @MainActor
    func testScreenshotPack_typedCost() {
        capture(pack: pack, scenario: "typedCost") { mode in
            let (detail, sheet) = reachSheet(item: openItem, mode: mode)
            sheet.typeCost("20")
            return detail.app
        }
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

    @MainActor
    func testScreenshotPack_toast() {
        capture(pack: pack, scenario: "toast") { mode in
            let (detail, sheet) = reachSheet(item: openItem, mode: mode)
            sheet.typeCost("20")
            sheet.submit.tap()
            XCTAssertTrue(sheet.toast.waitForExistence(timeout: 10))
            return detail.app
        }
    }
}
