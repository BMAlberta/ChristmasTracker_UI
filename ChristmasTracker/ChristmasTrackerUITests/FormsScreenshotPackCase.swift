//
//  FormsScreenshotPackCase.swift
//  ChristmasTrackerUITests
//
//  FRM1-6: shared base of the four form screenshot packs (Create list, Edit list, Add item, Edit item; no tests of its
//  own). Like the other packs they are NOT regression tests: they assert no pixels, are skipped in Full, Smoke and
//  Dashboard, and only have to reach the state and attach screenshots. They run only in the Screenshots plan
//  (`CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots`); export the PNGs with
//    xcrun xcresulttool export attachments --path <bundle> --output-path <NEW EMPTY folder>
//
//  Each test is one spec 04 scenario (ln1..ln4, le1..le3, in1..in6, ie1..ie2); it launches the app once per mode (light,
//  dark, accessibility5, accessibility5-dark; person hues are seeded by `-uiTestResetState`, UITestPersonHueSeed), gets
//  to the scenario's state, takes a shot at the top and after each swipe up (at most `maxSwipes`) until two shots in a
//  row are identical. Names: `<pack>-<scenario>-<mode>-<nn>`; a frame with the keyboard up is `...-kb`.
//

import XCTest

class FormsScreenshotPackCase: ItemFormUITestCase {

    typealias Mode = ListDetailScreenshotPackCase.Mode

    static var modes: [Mode] { ListDetailScreenshotPackCase.modes }

    static let maxSwipes = 6

    @MainActor
    func attach(_ screenshot: XCUIScreenshot, name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// Runs `scenario` in every mode: `reach` launches the app in the mode and returns it with the state on screen at
    /// the top of the form. A shot, then swipes up and shots until two in a row are identical.
    @MainActor
    func capture(
        pack: String, scenario: String, reach: @MainActor (Mode) -> XCUIApplication,
        afterwards: @MainActor (Mode, XCUIApplication) -> Void = { _, _ in }
    ) {
        for mode in Self.modes {
            let app = reach(mode)
            var previous = app.screenshot()
            var shot = 1
            attach(previous, name: "\(pack)-\(scenario)-\(mode.name)-\(String(format: "%02d", shot))")
            for _ in 0..<Self.maxSwipes {
                app.swipeUp()
                let next = app.screenshot()
                if next.pngRepresentation == previous.pngRepresentation { break }
                shot += 1
                attach(next, name: "\(pack)-\(scenario)-\(mode.name)-\(String(format: "%02d", shot))")
                previous = next
            }
            afterwards(mode, app)
            app.terminate()
        }
    }

    /// One frame now (for states that do not last, or with the keyboard up).
    @MainActor
    func shoot(_ app: XCUIApplication, pack: String, scenario: String, mode: Mode, suffix: String) {
        attach(app.screenshot(), name: "\(pack)-\(scenario)-\(mode.name)-\(suffix)")
    }

    /// Scrolls the form down (bounded) until `marker` is hittable. A guarded swipe: a sheet at its top would dismiss.
    @MainActor
    func scrollBack(to marker: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 8) {
        var swipes = 0
        while !marker.isHittable, swipes < maxSwipes {
            app.swipeDown()
            swipes += 1
        }
    }

    /// Scrolls up (bounded) until `target` is hittable.
    @MainActor
    func scrollTo(_ target: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 8) {
        var swipes = 0
        while !target.isHittable, swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
    }

    // MARK: Mode-aware openers

    @MainActor
    func openCreate(fixture: String, mode: Mode) -> CreateListScreen {
        let home = launchWithSystemSize(fixture: fixture, dynamicType: mode.dynamicType, appearance: mode.appearance)
        XCTAssertTrue(home.newButton.waitForExistence(timeout: 15), "dashboard.new is missing")
        home.newButton.tap()
        let form = CreateListScreen(app: home.app)
        XCTAssertTrue(form.waitUntilVisible(), "The Create list form did not open")
        return form
    }

    @MainActor
    func openEditList(_ id: String, fixture: String, mode: Mode) -> EditListScreen {
        let (_, detail) = openList(id, fixture: fixture, dynamicType: mode.dynamicType, appearance: mode.appearance)
        openActions(detail)
        let edit = detail.app.buttons[UITestIdentifiers.ListBody.menuEdit]
        XCTAssertTrue(edit.waitForExistence(timeout: 10), "Edit list is missing")
        edit.tap()
        let form = EditListScreen(app: detail.app)
        XCTAssertTrue(form.waitUntilVisible(), "The Edit list form did not open")
        return form
    }

    @MainActor
    func openAdd(list id: String, fixture: String, mode: Mode) -> (detail: ListDetailScreen, form: ItemFormScreen) {
        let (_, detail) = openList(id, fixture: fixture, dynamicType: mode.dynamicType, appearance: mode.appearance)
        return (detail, openAddForm(from: detail))
    }

    @MainActor
    func openEdit(
        list id: String, item itemId: String, fixture: String, mode: Mode
    ) -> (detail: ListDetailScreen, form: ItemFormScreen) {
        let (_, detail) = openList(id, fixture: fixture, dynamicType: mode.dynamicType, appearance: mode.appearance)
        let row = detail.row(id: itemId)
        XCTAssertTrue(row.waitForExistence(timeout: 15), "the row of \(itemId) is missing")
        _ = scrollUntilHittable(row, in: detail.app)
        row.tap()
        let edit = detail.app.navigationBars.buttons["Edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 15), "Item detail has no Edit button")
        edit.tap()
        let form = ItemFormScreen(app: detail.app, kind: .edit)
        XCTAssertTrue(form.waitUntilVisible(), "The Edit item form did not open")
        return (detail, form)
    }
}
