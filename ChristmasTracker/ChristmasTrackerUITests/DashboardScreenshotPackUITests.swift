//
//  DashboardScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S5: the dashboard SCREENSHOT PACK for the design review. It is NOT a regression test: it asserts
//  nothing about pixels, and it is excluded from Smoke, Full and Dashboard. It only has to run green and
//  attach one screenshot per variant. Run it with `scripts/ui-test.sh Screenshots` (plan
//  `Screenshots.xctestplan`, which selects only this class); the xcresult bundle path is printed by the
//  script. Export the PNGs with
//    xcrun xcresulttool export attachments --path <bundle> --output-path <empty folder>
//  The attachment names are stable: `<fixture>-<light|dark|accessibility5>-<detailed|compact|rows>`.
//
//  Variants per fixture (`dashFresh`, `dashNear`, `dashOver`, `dashAllBought`): Detailed, Compact and Rows in
//  light, in dark and at accessibility5 (light), the full matrix of 9 launches per fixture, 36 in all. In
//  addition `dashOver` gets `dashOver-light-detailed-lower`, a scrolled capture of the lower half of the
//  page (own and following; the archived link only when the fixture has one) at the default size.
//  Compact and Rows need the view switch, which sits in the SHOPPING FOR header; a fixture with no
//  shopping section (`dashAllBought`) has no switch, so its density is seeded by a first launch on the
//  `standard` fixture and the app is relaunched keeping the device state (the setting is saved).
//  Waits are on elements; the only checks are that the dashboard loaded and the density was applied.
//

import XCTest

final class DashboardScreenshotPackUITests: DashboardUITestCase {

    private struct Variant {
        let appearance: String
        let dynamicType: String?
        let density: DashboardHomeScreen.Density

        var appearanceName: String { dynamicType ?? appearance }
    }

    private static let variants: [Variant] = [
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
    private func launch(fixture: String, variant: Variant) -> DashboardHomeScreen {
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
    private func capture(fixture: String) {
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
    private func captureLowerHalf(fixture: String) {
        let home = launchDashboard(fixture: fixture, appearance: "light")
        // `dashOver` has no archived list, so there is no archived link to wait for: scroll to the end.
        for _ in 0..<3 { home.app.swipeUp() }
        let attachment = XCTAttachment(screenshot: home.app.screenshot())
        attachment.name = "\(fixture)-light-detailed-lower"
        attachment.lifetime = .keepAlways
        add(attachment)
        home.app.terminate()
    }

    @MainActor
    func testScreenshotPack_dashFresh() throws { capture(fixture: "dashFresh") }

    @MainActor
    func testScreenshotPack_dashNear() throws { capture(fixture: "dashNear") }

    @MainActor
    func testScreenshotPack_dashOver() throws { capture(fixture: "dashOver") }

    @MainActor
    func testScreenshotPack_dashAllBought() throws { capture(fixture: "dashAllBought") }
}
