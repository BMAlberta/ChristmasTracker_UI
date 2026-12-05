//
//  DashboardScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S5: the dashboard SCREENSHOT PACK for the design review. It is NOT a regression test: it asserts
//  nothing about pixels, and it is excluded from Smoke, Full and Dashboard. It only has to run green and
//  attach one screenshot per variant. Run it with `scripts/ui-test.sh Screenshots` (plan
//  `Screenshots.xctestplan`, which selects only this class); the xcresult bundle path is printed by the
//  script. Export the PNGs with
//    xcrun xcresulttool export attachments --path <bundle> --output-path <empty folder>
//  The attachment names are stable: `<fixture>-<light|dark|accessibility5>-<detailed|compact|rows>`.
//
//  Variants per fixture (`dashFresh`, `dashNear`, `dashOver`, `dashAllBought`): Detailed, Compact and Rows in
//  light, in dark and at accessibility5 (light), the full matrix of 9 launches per fixture, 36 in all. In
//  addition `dashOver` gets `dashOver-light-detailed-lower`, a scrolled capture of the lower half of the
//  page (own and following; the archived link only when the fixture has one) at the default size.
//  The density is the saved view mode, set at launch with `-uiTestDashboardDensity <detailed|compact|rows>`
//  (ui-test-speed-b S2b), so there is no tap on the view switch, no seeding run and no relaunch, also for a
//  fixture with no shopping section (`dashAllBought`).
//  Waits are on elements; the only checks are that the dashboard loaded and the density was applied.
//
//
//  ui-test-speed-b S1: one class per fixture (this one: dashFresh), shared helpers in DashboardScreenshotPackCase.
//

import XCTest

final class DashboardScreenshotPackUITests: DashboardScreenshotPackCase {

    @MainActor
    func testScreenshotPack_dashFresh() throws { capture(fixture: "dashFresh") }
}
