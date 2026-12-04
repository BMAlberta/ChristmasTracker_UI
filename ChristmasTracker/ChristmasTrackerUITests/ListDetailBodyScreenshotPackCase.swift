//
//  ListDetailBodyScreenshotPackCase.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: shared base of the four list detail BODY screenshot packs (no tests of its own). The
//  17 scenarios were one class of about 15 minutes; Xcode distributes parallel work per class, so they are now
//  four classes of similar cost (`ListDetailBodyScreenshotPackUITests`, `ListDetailBody2ScreenshotPackUITests`,
//  `ListDetailBody3ScreenshotPackUITests`, `ListDetailBody4ScreenshotPackUITests`). The behavior and the
//  attachment names are unchanged: `listDetailBody-<scenario>-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
//  See ListDetailBodyScreenshotPackUITests.swift for the full description of the pack.
//

import XCTest

class ListDetailBodyScreenshotPackCase: XCTestCase {

    struct Mode {
        let name: String
        let appearance: String
        let dynamicType: String?
    }

    static let modes = [
        Mode(name: "light", appearance: "light", dynamicType: nil),
        Mode(name: "dark", appearance: "dark", dynamicType: nil),
        Mode(name: "accessibility5", appearance: "light", dynamicType: "accessibility5"),
        Mode(name: "accessibility5-dark", appearance: "dark", dynamicType: "accessibility5")
    ]

    static let maxSwipes = 14

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func attach(_ screenshot: XCUIScreenshot, name: String) {
        let attachment = XCTAttachment(screenshot: screenshot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func capture(_ scenario: String) {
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
}
