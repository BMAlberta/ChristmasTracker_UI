//
//  ListDetailScreenshotPackCase.swift
//  ChristmasTrackerUITests
//
//  LST1-9: shared base of the three list detail screenshot packs of the REAL screen (sheets, purchase, states; no
//  tests of its own). Like the other packs they are NOT regression tests: they assert no pixels, are skipped in
//  Full, Smoke and Dashboard, and only have to reach the state and attach screenshots. They run only in the
//  category-complete Screenshots run (`scripts/ui-test.sh Screenshots`); export the PNGs with
//    xcrun xcresulttool export attachments --path <bundle> --output-path <NEW EMPTY folder>
//
//  Each test is one scenario; it launches the app once per mode (light, dark, accessibility5, accessibility5-dark),
//  gets to the scenario's state, takes a shot, then swipes up and shoots again until two shots in a row are
//  identical or `maxSwipes` is reached. Attachment names (stable):
//  `<pack>-<scenario>-<light|dark|accessibility5|accessibility5-dark>-<nn>`, nn from 01.
//

import XCTest

class ListDetailScreenshotPackCase: ListDetailUITestCase {

    struct Mode {
        let name: String
        let appearance: String
        let dynamicType: String?
    }

    /// Light only, or all four with `CT_SCREENSHOT_MATRIX=full` (ui-test-speed-b S2c, see `ScreenshotMatrix`).
    static let modes: [Mode] = {
        let all = [
            Mode(name: "light", appearance: "light", dynamicType: nil),
            Mode(name: "dark", appearance: "dark", dynamicType: nil),
            Mode(name: "accessibility5", appearance: "light", dynamicType: "accessibility5"),
            Mode(name: "accessibility5-dark", appearance: "dark", dynamicType: "accessibility5")
        ]
        return ScreenshotMatrix.isFull ? all : Array(all.prefix(1))
    }()

    static let maxSwipes = 6

    @MainActor
    func attach(_ screenshot: XCUIScreenshot, name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// ui-test-speed-b S2a: this loop keeps the full-screen PNG comparison. The states of these packs are sheets,
    /// the loading skeleton and the items-unavailable card, where a swipe moves a sheet or nothing behind it, so a
    /// row position would not tell whether the screen changed (the body packs use the last row, see
    /// ListDetailBodyScreenshotPackCase.bottomMarker).
    ///
    /// Runs `scenario` in every mode: `reach` launches the app in the mode and returns it with the state on screen.
    @MainActor
    func capture(pack: String, scenario: String, reach: @MainActor (Mode) -> XCUIApplication) {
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
            app.terminate()
        }
    }

    /// Opens the list `id` of `fixture` in `mode` and returns the detail.
    @MainActor
    func open(_ id: String, fixture: String, mode: Mode) -> ListDetailScreen {
        openList(id, fixture: fixture, dynamicType: mode.dynamicType, appearance: mode.appearance).detail
    }
}
