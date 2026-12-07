//
//  AddItemScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  FRM1-6: the SCREENSHOT PACK of the Add item form (see `FormsScreenshotPackCase`; NOT a regression test, skipped in
//  Full, run only in the Screenshots plan). Spec 04 section 9 ids: in1 (FRM-12, owner, not the recipient:
//  `mock-list-child`), in2 (FRM-13, your own list: `mock-list-self`), in3 (FRM-14, a member: surprise chip, purchase
//  switch on: `mock-list-member`; plus a frame with the decimal pad up), in4 (FRM-15, 2 x 40 added: the Record purchase
//  sheet opens prefilled), in5 (FRM-16, that sheet cancelled: the toast on the list; ONE frame, taken as soon as the toast
//  exists) and in6 (FRM-17, the failed create: `itemFormErrors`, banner with Retry and Dismiss).
//  Names: `addItem-<in1..in6>-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
//

import XCTest

final class AddItemScreenshotPackUITests: FormsScreenshotPackCase {

    private let pack = "addItem"
    private let ownerList = "mock-list-child"
    private let ownList = "mock-list-self"
    private let memberList = "mock-list-member"

    @MainActor
    func testScreenshotPack_in1_ownerNotRecipient() {
        capture(pack: pack, scenario: "in1") { mode in
            openAdd(list: ownerList, fixture: "standard", mode: mode).detail.app
        }
    }

    @MainActor
    func testScreenshotPack_in2_ownList() {
        capture(pack: pack, scenario: "in2") { mode in
            openAdd(list: ownList, fixture: "standard", mode: mode).detail.app
        }
    }

    @MainActor
    func testScreenshotPack_in3_memberSurprise() {
        capture(pack: pack, scenario: "in3", reach: { mode in
            openAdd(list: memberList, fixture: "standard", mode: mode).detail.app
        }, afterwards: { mode, app in
            let form = ItemFormScreen(app: app, kind: .add)
            form.reveal(form.priceField)
            form.focusAtEnd(form.priceField)
            if app.keyboards.count > 0 {
                shoot(app, pack: pack, scenario: "in3", mode: mode, suffix: "kb")
            } else {
                NSLog("FRM1-6 in3 %@: no software keyboard, kb frame not captured", mode.name)
            }
        })
    }

    @MainActor
    func testScreenshotPack_in4_overBudgetRecordPurchaseOpensPrefilled() {
        capture(pack: pack, scenario: "in4") { mode in
            let (detail, form) = openAdd(list: memberList, fixture: "standard", mode: mode)
            form.fillRequired(name: "Fake Gift", description: "A fake description")
            form.reveal(form.quantityIncrement)
            form.quantityIncrement.tap()
            form.type("40", into: form.priceField)
            if form.keyboardDone.exists { form.keyboardDone.tap() }
            form.reveal(form.actionButton)
            form.actionButton.tap()
            let sheet = AddItemPurchaseSheetScreen(app: detail.app)
            XCTAssertTrue(sheet.waitUntilVisible(), "in4 \(mode.name): the Record purchase sheet did not open")
            return detail.app
        }
    }

    @MainActor
    func testScreenshotPack_in5_purchaseCancelledToast() {
        for mode in Self.modes {
            let (detail, form) = openAdd(list: memberList, fixture: "standard", mode: mode)
            form.fillRequired(name: "Fake Gift", description: "A fake description")
            form.type("20", into: form.priceField)
            if form.keyboardDone.exists { form.keyboardDone.tap() }
            form.reveal(form.actionButton)
            form.actionButton.tap()
            let sheet = AddItemPurchaseSheetScreen(app: detail.app)
            XCTAssertTrue(sheet.waitUntilVisible(), "in5 \(mode.name): the Record purchase sheet did not open")
            sheet.cancel.tap()
            let toast = detail.app.descendants(matching: .any)[UITestIdentifiers.Buy.toast]
            XCTAssertTrue(toast.waitForExistence(timeout: 10), "in5 \(mode.name): no toast")
            // Shoot at once: the toast lasts about two seconds (see ListDetailPurchaseScreenshotPackUITests.toast).
            attach(detail.app.screenshot(), name: "\(pack)-in5-\(mode.name)-01")
            detail.app.terminate()
        }
    }

    @MainActor
    func testScreenshotPack_in6_failedCreateBanner() {
        capture(pack: pack, scenario: "in6") { mode in
            let (detail, form) = openAdd(list: ownerList, fixture: "itemFormErrors", mode: mode)
            form.fillRequired(name: "Fake Gift", description: "A fake description")
            if form.keyboardDone.exists { form.keyboardDone.tap() }
            form.reveal(form.actionButton)
            form.actionButton.tap()
            XCTAssertTrue(form.banner.waitForExistence(timeout: 15), "in6 \(mode.name): no failure banner")
            scrollBack(to: form.closeButton, in: detail.app)
            return detail.app
        }
    }
}
