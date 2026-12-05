//
//  FullErrorScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  ERR1-E3 (red until the implementer adds the `childrenFullError` fixture): the SCREENSHOT PACK of the
//  one full-error state (FullErrorStateView) for the design review. Like DashboardScreenshotPackUITests it
//  is NOT a regression test: it asserts no pixels, is excluded from Smoke, Full and Dashboard, and only
//  has to run green and attach one screenshot per variant. Run it with `scripts/ui-test.sh Screenshots`
//  and export the PNGs with
//    xcrun xcresulttool export attachments --path <bundle> --output-path <empty folder>
//
//  Screens (the component sits in a different container on each):
//  - Dashboard (fixture `dashFullError`): the dashboard's own scroll container.
//  - Children (fixture `childrenFullError`): a pushed screen where the component is a `List` row. Reached
//    by signing in (the dashboard loads normally), opening the Profile tab and tapping the Children row.
//
//  Variants per screen, the same three appearances as the dashboard pack: light, dark, and accessibility5
//  (light). Attachment names (stable): `fullError-<dashboard|children>-<light|dark|accessibility5>`.
//  6 images in all.
//
//  Contract used:
//  - `childrenFullError` (NEW MockFixture case): standard data; the FIRST `fetchChildren` (the mock child
//    repository, which reads `MockListRepository.childrenOfUser`) throws, the next one answers. The list
//    fetch is NOT scripted, so the dashboard loads and the Profile tab is reachable.
//  - The Children full error has no accessibility identifier; it is found by its label text
//    ("Couldn't load your children ...") and its button titled "Retry".
//

import XCTest

final class FullErrorScreenshotPackUITests: DashboardUITestCase {

    private struct Variant {
        let appearance: String
        let dynamicType: String?

        var name: String { dynamicType ?? appearance }
    }

    /// Light only, or the three with `CT_SCREENSHOT_MATRIX=full` (ui-test-speed-b S2c, see `ScreenshotMatrix`).
    private static let variants: [Variant] = {
        let all = [
            Variant(appearance: "light", dynamicType: nil),
            Variant(appearance: "dark", dynamicType: nil),
            Variant(appearance: "light", dynamicType: "accessibility5")
        ]
        return ScreenshotMatrix.isFull ? all : Array(all.prefix(1))
    }()

    @MainActor
    private func attach(_ app: XCUIApplication, name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func signIn(_ app: XCUIApplication) {
        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: "test@example.com", password: "Password123!")
    }

    // MARK: Dashboard

    @MainActor
    func testScreenshotPack_fullError_dashboard() throws {
        for variant in Self.variants {
            let app = UITestLaunch.launchApp(
                fixture: "dashFullError", dynamicType: variant.dynamicType, appearance: variant.appearance,
                now: Self.pinnedNow
            )
            signIn(app)
            let home = DashboardHomeScreen(app: app)
            XCTAssertTrue(
                home.fullError.waitForExistence(timeout: 20),
                "dashFullError \(variant.name): dashboard.error (the full-error state) did not appear"
            )
            XCTAssertTrue(home.fullErrorRetry.exists, "dashFullError \(variant.name): the Retry button is missing")
            attach(app, name: "fullError-dashboard-\(variant.name)")
            app.terminate()
        }
    }

    // MARK: Children (pushed screen, List row)

    /// The full-error element of the Children screen, found by its label (it has no identifier).
    @MainActor
    private func childrenFullError(in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Couldn't load your children"))
            .firstMatch
    }

    /// Opens Profile and taps the Children row, scrolling (bounded) when large type pushes it off screen.
    @MainActor
    private func openChildren(in app: XCUIApplication) {
        let profileTab = app.tabBars.buttons["Profile"]
        XCTAssertTrue(profileTab.waitForExistence(timeout: 10), "the Profile tab is missing")
        profileTab.tap()
        let row = app.descendants(matching: .any)["profile.childrenRow"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "profile.childrenRow is missing")
        var swipes = 0
        while !row.isHittable, swipes < 8 {
            app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(row.isHittable, "profile.childrenRow is not reachable")
        row.tap()
    }

    @MainActor
    func testScreenshotPack_fullError_children() throws {
        for variant in Self.variants {
            let home = launchDashboard(
                fixture: "childrenFullError", dynamicType: variant.dynamicType, appearance: variant.appearance
            )
            let app = home.app
            openChildren(in: app)
            XCTAssertTrue(
                childrenFullError(in: app).waitForExistence(timeout: 20),
                "childrenFullError \(variant.name): the Children full-error state did not appear"
            )
            XCTAssertTrue(app.buttons["Retry"].exists, "childrenFullError \(variant.name): the Retry button is missing")
            attach(app, name: "fullError-children-\(variant.name)")
            app.terminate()
        }
    }
}
