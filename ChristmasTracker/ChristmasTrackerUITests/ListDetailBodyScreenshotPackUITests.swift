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
//  swipe up, until the screen stops changing (two identical shots in a row) or after 14 swipes.
//
//  Attachment names (stable): `listDetailBody-<scenario>-<light|dark|accessibility5|accessibility5-dark>-<nn>`,
//  nn from 01.
//

import XCTest

final class ListDetailBodyScreenshotPackUITests: XCTestCase {

    private struct Mode {
        let name: String
        let appearance: String
        let dynamicType: String?
    }

    private static let modes = [
        Mode(name: "light", appearance: "light", dynamicType: nil),
        Mode(name: "dark", appearance: "dark", dynamicType: nil),
        Mode(name: "accessibility5", appearance: "light", dynamicType: "accessibility5"),
        Mode(name: "accessibility5-dark", appearance: "dark", dynamicType: "accessibility5")
    ]

    private static let maxSwipes = 14

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    private func attach(_ screenshot: XCUIScreenshot, name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func capture(_ scenario: String) {
        for mode in Self.modes {
            let app = XCUIApplication()
            app.launchArguments = UITestLaunch.arguments(dynamicType: mode.dynamicType, appearance: mode.appearance)
                + ["-uiTestListDetailBody", scenario]
            app.launch()
            let root = app.descendants(matching: .any)[UITestIdentifiers.ListDetail.root]
            XCTAssertTrue(root.waitForExistence(timeout: 20), "\(scenario) \(mode.name): the list detail body did not appear")
            var previous = app.screenshot()
            var shot = 1
            attach(previous, name: "listDetailBody-\(scenario)-\(mode.name)-\(String(format: "%02d", shot))")
            for _ in 0..<Self.maxSwipes {
                app.swipeUp()
                let next = app.screenshot()
                if next.pngRepresentation == previous.pngRepresentation { break }
                shot += 1
                attach(next, name: "listDetailBody-\(scenario)-\(mode.name)-\(String(format: "%02d", shot))")
                previous = next
            }
            app.terminate()
        }
    }

    @MainActor func testScreenshotPack_shopper() { capture("shopper") }
    @MainActor func testScreenshotPack_shopperCompact() { capture("shopperCompact") }
    @MainActor func testScreenshotPack_shopperGallery() { capture("shopperGallery") }
    @MainActor func testScreenshotPack_nearLimit() { capture("nearLimit") }
    @MainActor func testScreenshotPack_overBudget() { capture("overBudget") }
    @MainActor func testScreenshotPack_allBought() { capture("allBought") }
    @MainActor func testScreenshotPack_coOwner() { capture("coOwner") }
    @MainActor func testScreenshotPack_member() { capture("member") }
    @MainActor func testScreenshotPack_recipient() { capture("recipient") }
    @MainActor func testScreenshotPack_viewer() { capture("viewer") }
    @MainActor func testScreenshotPack_blindCoOwner() { capture("blindCoOwner") }
    @MainActor func testScreenshotPack_archived() { capture("archived") }
    @MainActor func testScreenshotPack_emptyCanAdd() { capture("emptyCanAdd") }
    @MainActor func testScreenshotPack_emptyRecipient() { capture("emptyRecipient") }
    @MainActor func testScreenshotPack_emptyCannotAdd() { capture("emptyCannotAdd") }
    @MainActor func testScreenshotPack_stress() { capture("stress") }
    @MainActor func testScreenshotPack_stressGallery() { capture("stressGallery") }
}
