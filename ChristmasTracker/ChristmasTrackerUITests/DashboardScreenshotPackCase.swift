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

    /// Launches `fixture` in `density`, with the density applied before the screenshot.
    @MainActor
    func launch(fixture: String, variant: Variant) -> DashboardHomeScreen {
        let home = launchDashboard(fixture: fixture, dynamicType: variant.dynamicType, appearance: variant.appearance)
        guard variant.density != .detailed else { return home }
        if home.viewSwitch(variant.density).waitForExistence(timeout: 5) {
            home.scrollUntilHittable(home.viewSwitch(variant.density))
            XCTAssertTrue(home.select(variant.density), "could not select \(variant.density) on \(fixture)")
            return home
        }
        // No switch on this fixture: seed the saved setting on `standard`, then relaunch keeping the state.
        home.app.terminate()
        let seed = launchDashboard(fixture: "standard")
        XCTAssertTrue(seed.select(variant.density), "could not seed \(variant.density): the view switch is missing on the standard fixture")
        seed.app.terminate()
        let app = UITestLaunch.launchApp(
            fixture: fixture, dynamicType: variant.dynamicType, appearance: variant.appearance,
            now: Self.pinnedNow, resetState: false, signedIn: true
        )
        return signInAndWait(app: app)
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
