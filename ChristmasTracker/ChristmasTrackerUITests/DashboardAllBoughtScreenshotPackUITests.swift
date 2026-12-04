//
//  DashboardAllBoughtScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: the dashAllBought screenshot pack, split out of DashboardScreenshotPackUITests so parallel workers
//  can share the work (see that file for the full description). Helpers: DashboardScreenshotPackCase.
//

import XCTest

final class DashboardAllBoughtScreenshotPackUITests: DashboardScreenshotPackCase {

    @MainActor
    func testScreenshotPack_dashAllBought() throws { capture(fixture: "dashAllBought") }
}
