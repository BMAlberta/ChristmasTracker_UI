//
//  DashboardScreenshotPackCase.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: shared base of the four dashboard screenshot packs (no tests of its own). The pack was one
//  class with four tests (one per fixture); Xcode distributes parallel work per class, so each fixture now has its
//  own class: `DashboardScreenshotPackUITests` (dashFresh), `DashboardNearScreenshotPackUITests` (dashNear),
//  `DashboardOverScreenshotPackUITests` (dashOver) and `DashboardAllBoughtScreenshotPackUITests` (dashAllBought).
//  Behavior and attachment names are unchanged; see DashboardScreenshotPackUITests.swift for the full description.
//

import XCTest

class DashboardScreenshotPackCase: DashboardUITestCase {

    struct Variant {
        let appearance: String
        let dynamicType: String?
        let density: DashboardHomeScreen.Density

        var appearanceName: String { dynamicType ?? appearance }
    }

    /// The light variants (Detailed, Compact, Rows) always; dark and accessibility5 only with
    /// `CT_SCREENSHOT_MATRIX=full` (ui-test-speed-b S2c, see `ScreenshotMatrix`).
    static let variants: [Variant] = {
        let densities: [DashboardHomeScreen.Density] = [.detailed, .compact, .rows]
        let light = densities.map { Variant(appearance: "light", dynamicType: nil, density: $0) }
        guard ScreenshotMatrix.isFull else { return light }
        return light
            + densities.map { Variant(appearance: "dark", dynamicType: nil, density: $0) }
            + densities.map { Variant(appearance: "light", dynamicType: "accessibility5", density: $0) }
    }()

    /// Launches `fixture` with the density as the saved view mode (`-uiTestDashboardDensity`, ui-test-speed-b S2b),
    /// so no tap on the view switch is needed and a fixture without a shopping section (`dashAllBought`) works too.
    @MainActor
    func launch(fixture: String, variant: Variant) -> DashboardHomeScreen {
        launchDashboard(
            fixture: fixture, dynamicType: variant.dynamicType, appearance: variant.appearance,
            dashboardDensity: variant.density.rawValue
        )
    }

    @MainActor
    func capture(fixture: String) {
        for variant in Self.variants {
            let home = launch(fixture: fixture, variant: variant)
            XCTAssertTrue(
                home.entry(id: "mock-list-child", in: variant.density).waitForExistence(timeout: 10),
                "\(fixture): the density \(variant.density) was not applied"
            )
            let attachment = XCTAttachment(screenshot: home.app.screenshot())
            attachment.name = "\(fixture)-\(variant.appearanceName)-\(variant.density.rawValue)"
            attachment.lifetime = .keepAlways
            add(attachment)
            if variant.dynamicType != nil { captureScrolled(home, name: attachment.name ?? fixture) }
            home.app.terminate()
        }
        if fixture == "dashOver" { captureLowerHalf(fixture: fixture) }
    }

    /// POLISH2-2 (R6): at accessibility5 the first screen shows only the header, so one more frame, `<name>-lower`, is
    /// taken after scrolling until a card or row is on screen. Early stop (ui-test-speed-b rule): the last entry's
    /// key (identifier and minY) is unchanged after a swipe, so the page stopped moving. Bounded by 6 swipes.
    @MainActor
    func captureScrolled(_ home: DashboardHomeScreen, name: String) {
        func marker() -> (key: String, onScreen: Bool)? {
            let entries = home.entries
            let count = entries.count
            guard count > 0 else { return nil }
            let last = entries.element(boundBy: count - 1)
            let frame = last.frame
            return ("\(last.identifier)@\(frame.minY)", frame.intersects(home.screenFrame) && !frame.isEmpty)
        }
        func anyEntryOnScreen() -> Bool {
            let entries = home.entries
            return (0..<entries.count).contains { index in
                let frame = entries.element(boundBy: index).frame
                return frame.intersects(home.screenFrame) && !frame.isEmpty
            }
        }
        var previous = marker()
        for _ in 0..<6 {
            home.app.swipeUp()
            if anyEntryOnScreen() { break }
            let now = marker()
            if let now, let previous, now.key == previous.key { break }
            previous = now
        }
        let attachment = XCTAttachment(screenshot: home.app.screenshot())
        attachment.name = "\(name)-lower"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    /// The lower half of the page (own, following, archived link) in Detailed at the default size, scrolled.
    @MainActor
    func captureLowerHalf(fixture: String) {
        let home = launchDashboard(fixture: fixture, appearance: "light")
        // `dashOver` has no archived list, so there is no archived link to wait for: scroll to the end.
        for _ in 0..<3 { home.app.swipeUp() }
        let attachment = XCTAttachment(screenshot: home.app.screenshot())
        attachment.name = "\(fixture)-light-detailed-lower"
        attachment.lifetime = .keepAlways
        add(attachment)
        home.app.terminate()
    }
}
