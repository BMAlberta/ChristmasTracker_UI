//
//  ListDetailBody3ScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: part of the list detail body screenshot pack; see ListDetailBodyScreenshotPackUITests.swift.
//  Base class: ListDetailBodyScreenshotPackCase.
//

import XCTest

final class ListDetailBody3ScreenshotPackUITests: ListDetailBodyScreenshotPackCase {

    @MainActor func testScreenshotPack_shopper() { capture("shopper") }
    @MainActor func testScreenshotPack_coOwner() { capture("coOwner") }
    @MainActor func testScreenshotPack_member() { capture("member") }
    @MainActor func testScreenshotPack_emptyCannotAdd() { capture("emptyCannotAdd") }
    @MainActor func testScreenshotPack_blindCoOwner() { capture("blindCoOwner") }

    /// POLISH5-4 (F2, task 2): the surprises and the bought group headers of the shopper body at accessibility5 (light
    /// and dark with the full matrix; light only otherwise). The page is scrolled (bounded) until the header is on
    /// screen, then one frame per header: `listDetailBody-groupHeaders-<mode>-<surprises|bought>`.
    @MainActor
    func testScreenshotPack_groupHeaders() {
        let large = Self.modes.filter { $0.dynamicType == "accessibility5" }
        let modes = large.isEmpty
            ? [Mode(name: "accessibility5", appearance: "light", dynamicType: "accessibility5")] : large
        for mode in modes {
            let app = XCUIApplication()
            app.launchArguments = UITestLaunch.arguments(dynamicType: mode.dynamicType, appearance: mode.appearance)
                + ["-uiTestListDetailBody", "shopper"]
            app.launch()
            XCTAssertTrue(
                app.descendants(matching: .any)[UITestIdentifiers.ListDetail.root].waitForExistence(timeout: 20),
                "groupHeaders \(mode.name): the body did not appear"
            )
            // Page order is open, bought, surprises: bought first, so the downward scroll never passes the next header.
            for (name, id) in [("bought", UITestIdentifiers.ListBody.groupBought),
                               ("surprises", UITestIdentifiers.ListBody.groupSurprises)] {
                let header = app.descendants(matching: .any)[id]
                var swipes = 0
                while !(header.exists && header.frame.intersects(app.frame) && header.isHittable), swipes < Self.maxSwipes {
                    app.swipeUp()
                    swipes += 1
                }
                XCTAssertTrue(header.exists, "groupHeaders \(mode.name): no \(name) header")
                attach(app.screenshot(), name: "listDetailBody-groupHeaders-\(mode.name)-\(name)")
            }
            app.terminate()
        }
    }
}
