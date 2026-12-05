//
//  ListDetailBodyScreenshotPackCase.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: shared base of the four list detail BODY screenshot packs (no tests of its own). The
//  17 scenarios were one class of about 15 minutes; Xcode distributes parallel work per class, so they are now
//  four classes of similar cost (`ListDetailBodyScreenshotPackUITests`, `ListDetailBody2ScreenshotPackUITests`,
//  `ListDetailBody3ScreenshotPackUITests`, `ListDetailBody4ScreenshotPackUITests`). The behavior and the
//  attachment names are unchanged: `listDetailBody-<scenario>-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
//  See ListDetailBodyScreenshotPackUITests.swift for the full description of the pack.
//

import XCTest

class ListDetailBodyScreenshotPackCase: XCTestCase {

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

    static let maxSwipes = 14

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func attach(_ screenshot: XCUIScreenshot, name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The last `list.item.*` or `list.empty*` element in tree order (the last row, or the empty card): its
    /// identifier and top edge, and whether it is on screen. Rows are in reading order, so the last one is the
    /// bottom of the page; two reads with the same key mean the page stopped scrolling. nil when the page has none
    /// (the loading or error states do not occur in this pack).
    @MainActor
    func bottomMarker(_ app: XCUIApplication) -> (key: String, onScreen: Bool)? {
        let rows = app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH 'list.item.' OR identifier BEGINSWITH 'list.empty'")
        )
        let count = rows.count
        guard count > 0 else { return nil }
        let last = rows.element(boundBy: count - 1)
        let frame = last.frame
        return ("\(last.identifier)@\(frame.minY)", frame.intersects(app.frame) && !frame.isEmpty)
    }

    @MainActor
    func capture(_ scenario: String) {
        for mode in Self.modes {
            let app = XCUIApplication()
            app.launchArguments = UITestLaunch.arguments(dynamicType: mode.dynamicType, appearance: mode.appearance)
                + ["-uiTestListDetailBody", scenario]
            app.launch()
            let root = app.descendants(matching: .any)[UITestIdentifiers.ListDetail.root]
            XCTAssertTrue(root.waitForExistence(timeout: 20), "\(scenario) \(mode.name): the list detail body did not appear")
            var previous = app.screenshot()
            var shot = 1
            attach(previous, name: "listDetailBody-\(scenario)-\(mode.name)-\(String(format: "%02d", shot))")
            var marker = bottomMarker(app)
            for _ in 0..<Self.maxSwipes {
                app.swipeUp()
                // ui-test-speed-b S2a: the page is at its end when the last row did not move (and is on screen).
                // The full-screen PNG comparison of the old loop is only used when the marker is missing, or
                // is unchanged while off screen (cannot tell).
                let now = bottomMarker(app)
                if let now, let marker, now.key == marker.key, now.onScreen { break }
                let next = app.screenshot()
                let inconclusive = now == nil || marker == nil || now?.key == marker?.key
                if inconclusive, next.pngRepresentation == previous.pngRepresentation { break }
                shot += 1
                attach(next, name: "listDetailBody-\(scenario)-\(mode.name)-\(String(format: "%02d", shot))")
                previous = next
                marker = now
            }
            app.terminate()
        }
    }
}
