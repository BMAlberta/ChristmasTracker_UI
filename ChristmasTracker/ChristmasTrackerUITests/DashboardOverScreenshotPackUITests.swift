//
//  DashboardOverScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: the dashOver screenshot pack, split out of DashboardScreenshotPackUITests so parallel workers
//  can share the work (see that file for the full description). Helpers: DashboardScreenshotPackCase.
//

import XCTest

final class DashboardOverScreenshotPackUITests: DashboardScreenshotPackCase {

    @MainActor
    func testScreenshotPack_dashOver() throws { capture(fixture: "dashOver") }

    /// POLISH6-4 (V3): the Rows density at accessibility5 in dark, which the base matrix has no mode for (the Over by
    /// tile tone, spec 01 section 5.3). Same attachment names as the base pack: `dashOver-accessibility5-dark-rows`
    /// and `-lower`. Only with `CT_SCREENSHOT_MATRIX=full`, like the other non-light modes.
    @MainActor
    func testScreenshotPack_dashOverRowsAccessibility5Dark() throws {
        try XCTSkipUnless(ScreenshotMatrix.isFull, "accessibility5-dark needs CT_SCREENSHOT_MATRIX=full")
        let variant = Variant(appearance: "dark", dynamicType: "accessibility5", density: .rows)
        let home = launch(fixture: "dashOver", variant: variant)
        XCTAssertTrue(
            home.entry(id: "mock-list-child", in: .rows).waitForExistence(timeout: 10),
            "dashOver: the Rows density was not applied"
        )
        let name = "dashOver-accessibility5-dark-rows"
        let attachment = XCTAttachment(screenshot: home.app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        captureScrolled(home, name: name)
        home.app.terminate()
    }
}
