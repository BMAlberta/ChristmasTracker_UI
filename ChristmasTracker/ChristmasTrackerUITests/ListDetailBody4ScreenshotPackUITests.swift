//
//  ListDetailBody4ScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: part of the list detail body screenshot pack; see ListDetailBodyScreenshotPackUITests.swift.
//  Base class: ListDetailBodyScreenshotPackCase.
//

import XCTest

final class ListDetailBody4ScreenshotPackUITests: ListDetailBodyScreenshotPackCase {

    @MainActor func testScreenshotPack_shopperGallery() { capture("shopperGallery") }
    @MainActor func testScreenshotPack_recipient() { capture("recipient") }
    @MainActor func testScreenshotPack_viewer() { capture("viewer") }
    @MainActor func testScreenshotPack_archived() { capture("archived") }
}
