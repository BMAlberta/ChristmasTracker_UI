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

    static let variants: [Variant] = [
        Variant(appearance: "light", dynamicType: nil, density: .detailed),
        Variant(appearance: "light", dynamicType: nil, density: .compact),
        Variant(appearance: "light", dynamicType: nil, density: .rows),
        Variant(appearance: "dark", dynamicType: nil, density: .detailed),
        Variant(appearance: "dark", dynamicType: nil, density: .compact),
        Variant(appearance: "dark", dynamicType: nil, density: .rows),
        Variant(appearance: "light", dynamicType: "accessibility5", density: .detailed),
        Variant(appearance: "light", dynamicType: "accessibility5", density: .compact),
        Variant(appearance: "light", dynamicType: "accessibility5", density: .rows)
    ]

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
            home.app.terminate()
        }
        if fixture == "dashOver" { captureLowerHalf(fixture: fixture) }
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
