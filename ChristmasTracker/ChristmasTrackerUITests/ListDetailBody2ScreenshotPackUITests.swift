//
//  ListDetailBody2ScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: part of the list detail body screenshot pack; see ListDetailBodyScreenshotPackUITests.swift.
//  Base class: ListDetailBodyScreenshotPackCase.
//

import XCTest

final class ListDetailBody2ScreenshotPackUITests: ListDetailBodyScreenshotPackCase {

    @MainActor func testScreenshotPack_stressGallery() { capture("stressGallery") }
    @MainActor func testScreenshotPack_overBudget() { capture("overBudget") }
    @MainActor func testScreenshotPack_allBought() { capture("allBought") }
    @MainActor func testScreenshotPack_emptyRecipient() { capture("emptyRecipient") }
}
