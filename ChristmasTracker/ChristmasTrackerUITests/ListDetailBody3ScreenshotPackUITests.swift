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
}
