//
//  CreateListScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  FRM1-6: the SCREENSHOT PACK of the Create list form (see `FormsScreenshotPackCase`; NOT a regression test, skipped in
//  Full, run only in the Screenshots plan). Spec 04 section 9 ids: ln1 (FRM-1, two children, Tommy chosen, plus a frame
//  with the keyboard up), ln2 (FRM-2, no children), ln3 (FRM-3, the 409 banner with "Open the existing list") and ln4
//  (FRM-4, the failed create with Retry). ln3 and ln4 use the `createListErrors` fixture.
//  Names: `createList-<ln1..ln4>-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
//

import XCTest

final class CreateListScreenshotPackUITests: FormsScreenshotPackCase {

    private let pack = "createList"
    private let tommy = "mock-child-charlie"
    private let dana = "mock-child-dana"

    /// Taps the row of `id` (scrolling to it) and scrolls back to the top of the form.
    @MainActor
    private func choose(_ id: String, on form: CreateListScreen) {
        let row = form.recipientRow(id: id)
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the row of \(id) is missing")
        scrollTo(row, in: form.app)
        row.tap()
        scrollBack(to: form.cancelButton, in: form.app)
    }

    @MainActor
    func testScreenshotPack_ln1_twoChildrenTommyChosen() {
        capture(pack: pack, scenario: "ln1", reach: { mode in
            let form = openCreate(fixture: "createListErrors", mode: mode)
            choose(tommy, on: form)
            return form.app
        }, afterwards: { mode, app in
            let form = CreateListScreen(app: app)
            scrollBack(to: form.nameField, in: app)
            form.focusNameAtEnd()
            if form.app.keyboards.count > 0 {
                shoot(app, pack: pack, scenario: "ln1", mode: mode, suffix: "kb")
            } else {
                NSLog("FRM1-6 ln1 %@: no software keyboard, kb frame not captured", mode.name)
            }
        })
    }

    @MainActor
    func testScreenshotPack_ln2_noChildren() {
        capture(pack: pack, scenario: "ln2") { mode in
            openCreate(fixture: "emptyLists", mode: mode).app
        }
    }

    @MainActor
    func testScreenshotPack_ln3_existingListBanner() {
        capture(pack: pack, scenario: "ln3") { mode in
            let form = openCreate(fixture: "createListErrors", mode: mode)
            choose(tommy, on: form)
            scrollTo(form.createButton, in: form.app)
            form.createButton.tap()
            XCTAssertTrue(form.banner.waitForExistence(timeout: 15), "ln3 \(mode.name): no 409 banner")
            scrollBack(to: form.cancelButton, in: form.app)
            return form.app
        }
    }

    @MainActor
    func testScreenshotPack_ln4_failedCreateBanner() {
        capture(pack: pack, scenario: "ln4") { mode in
            let form = openCreate(fixture: "createListErrors", mode: mode)
            choose(dana, on: form)
            scrollTo(form.createButton, in: form.app)
            form.createButton.tap()
            XCTAssertTrue(form.banner.waitForExistence(timeout: 15), "ln4 \(mode.name): no failure banner")
            scrollBack(to: form.cancelButton, in: form.app)
            return form.app
        }
    }
}
