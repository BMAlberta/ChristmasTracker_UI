//
//  ListDetailBodyScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-6b: the SCREENSHOT PACK of the list detail body (header, item rows, gallery cards, groups, empty card)
//  for the design review. Like the other packs it is NOT a regression test: it asserts no pixels, is excluded
//  from Smoke, Full and Dashboard, and only has to run green and attach screenshots. Run it with
//  `scripts/ui-test.sh Screenshots` and export the PNGs with
//    xcrun xcresulttool export attachments --path <bundle> --output-path <NEW EMPTY folder>
//
//  The body of each fixture scenario (`ListDetailBodyScenario`) is shown by the app's UI-test-only host, reached
//  with `-uiTestListDetailBody <scenario>` (ignored in production). One test per scenario; each launches the app
//  in four modes (light, dark, accessibility5 and accessibility5 dark) and takes a shot at the top and after each
//  swipe up, until the page stops scrolling (the last row stops moving; ui-test-speed-b S2a) or after 14 swipes.
//
//  ui-test-speed-b S1: the scenarios are split over four classes (shared base: ListDetailBodyScreenshotPackCase)
//  so parallel workers can share them; this file holds the scenarios below.
//
//  Attachment names (stable): `listDetailBody-<scenario>-<light|dark|accessibility5|accessibility5-dark>-<nn>`,
//  nn from 01.
//

import XCTest

final class ListDetailBodyScreenshotPackUITests: ListDetailBodyScreenshotPackCase {

    @MainActor func testScreenshotPack_stress() { capture("stress") }
    @MainActor func testScreenshotPack_shopperCompact() { capture("shopperCompact") }
    @MainActor func testScreenshotPack_nearLimit() { capture("nearLimit") }
    @MainActor func testScreenshotPack_emptyCanAdd() { capture("emptyCanAdd") }
}
