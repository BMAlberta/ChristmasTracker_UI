//
//  DashboardNearScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: the dashNear screenshot pack, split out of DashboardScreenshotPackUITests so parallel workers
//  can share the work (see that file for the full description). Helpers: DashboardScreenshotPackCase.
//

import XCTest

final class DashboardNearScreenshotPackUITests: DashboardScreenshotPackCase {

    @MainActor
    func testScreenshotPack_dashNear() throws { capture(fixture: "dashNear") }
}
