//
//  ListDetailComponentsScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-5d: the SCREENSHOT PACK of the list detail components (LST1-5a to 5c) for the design review. Like the
//  other packs it is NOT a regression test: it asserts no pixels, is excluded from Smoke, Full and Dashboard,
//  and only has to run green and attach screenshots. Run it with `scripts/ui-test.sh Screenshots` and export
//  the PNGs with
//    xcrun xcresulttool export attachments --path <bundle> --output-path <NEW EMPTY folder>
//
//  The gallery (`ListDetailComponentGallery`) is reached with the launch argument `-uiTestComponentGallery`,
//  which the app ignores in production. It is one scrollable screen; the pack takes a shot at the top and then
//  after each swipe up until the end marker `gallery.end` is on screen (bounded at 24 swipes).
//
//  Modes: light, dark, accessibility5 (light) and accessibility5-dark. Attachment names (stable):
//  `listDetailGallery-<light|dark|accessibility5|accessibility5-dark>-<nn>`, nn from 01.
//

import XCTest

final class ListDetailComponentsScreenshotPackUITests: XCTestCase {

    private struct Mode {
        let name: String
        let appearance: String
        let dynamicType: String?
    }

    private static let modes = [
        Mode(name: "light", appearance: "light", dynamicType: nil),
        Mode(name: "dark", appearance: "dark", dynamicType: nil),
        Mode(name: "accessibility5", appearance: "light", dynamicType: "accessibility5"),
        Mode(name: "accessibility5-dark", appearance: "dark", dynamicType: "accessibility5")
    ]

    private static let maxSwipes = 24

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func capture(_ mode: Mode) {
        let app = XCUIApplication()
        app.launchArguments = UITestLaunch.arguments(dynamicType: mode.dynamicType, appearance: mode.appearance)
            + ["-uiTestComponentGallery"]
        app.launch()
        let root = app.descendants(matching: .any)["gallery.root"]
        XCTAssertTrue(root.waitForExistence(timeout: 20), "\(mode.name): the component gallery did not appear")
        let end = app.descendants(matching: .any)["gallery.end"]
        var shot = 1
        attach(app, name: "listDetailGallery-\(mode.name)-\(String(format: "%02d", shot))")
        var swipes = 0
        while !end.isHittable, swipes < Self.maxSwipes {
            app.swipeUp()
            swipes += 1
            shot += 1
            attach(app, name: "listDetailGallery-\(mode.name)-\(String(format: "%02d", shot))")
        }
        // The toast shows only in the last section: wait for it and take a final shot with it on screen.
        // The marker can be hittable before the toast block is half on screen, so swipe on (bounded) until it is.
        let toast = app.descendants(matching: .any)["toast"]
        var extra = 0
        while !toast.waitForExistence(timeout: 2), extra < 4 {
            app.swipeUp()
            extra += 1
        }
        shot += 1
        attach(app, name: "listDetailGallery-\(mode.name)-\(String(format: "%02d", shot))-toast")
        app.terminate()
    }

    @MainActor
    func testScreenshotPack_listDetailGallery_light() throws { capture(Self.modes[0]) }

    @MainActor
    func testScreenshotPack_listDetailGallery_dark() throws {
        try XCTSkipUnless(ScreenshotMatrix.isFull, "CT_SCREENSHOT_MATRIX=full runs the dark and accessibility5 modes")
        capture(Self.modes[1])
    }

    @MainActor
    func testScreenshotPack_listDetailGallery_accessibility5() throws {
        try XCTSkipUnless(ScreenshotMatrix.isFull, "CT_SCREENSHOT_MATRIX=full runs the dark and accessibility5 modes")
        capture(Self.modes[2])
    }

    @MainActor
    func testScreenshotPack_listDetailGallery_accessibility5Dark() throws {
        try XCTSkipUnless(ScreenshotMatrix.isFull, "CT_SCREENSHOT_MATRIX=full runs the dark and accessibility5 modes")
        capture(Self.modes[3])
    }
}
