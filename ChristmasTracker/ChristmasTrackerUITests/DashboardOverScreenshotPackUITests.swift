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
}
