//
//  DashboardStateUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3 (mock lane, red until S4/S5): loading, stale and the saved view setting of the redesigned
//  dashboard (DSH-10, DSH-11, DSH-12). No fixed sleeps: every wait is on an element.
//
//  Contract used:
//  - dashStale: the list repository answers ok, throws, ok. The launch load is the first call; a pull
//    to refresh is the second (fails: banner with "Retry"); Retry is the third (ok).
//  - dashSlowLoad: the first load takes MockFixture.slowLoadDelay (3 s or more). `dashboard.loading`
//    (the skeleton, with a non-empty label for VoiceOver) shows until the content replaces it.
//  - The view switches carry the selected trait (`isSelected`). Detailed and Compact show
//    `dashboard.card.<id>`, Rows shows `dashboard.row.<id>`. Scroll position kept on switching (spec 5)
//    is not covered here: it needs content taller than the screen.
//

import XCTest

final class DashboardStateUITests: DashboardUITestCase {

    private let child = "mock-list-child"

    // MARK: DSH-10 stale

    @MainActor
    func testDSH10_stale_failedRefreshShowsBannerKeepsDataAndRetryClearsIt() throws {
        let home = launchDashboard(fixture: "dashStale")
        XCTAssertTrue(home.card(id: child).exists, "the first load did not show the data")
        XCTAssertFalse(home.bannerStale.exists, "the stale banner shows before any refresh failed")

        home.pullToRefresh()
        XCTAssertTrue(home.bannerStale.waitForExistence(timeout: 20), "the stale banner did not appear after a failed refresh")
        XCTAssertTrue(home.bannerStale.label.contains("Couldn't update. Showing saved data."), "banner: \(home.bannerStale.label)")
        XCTAssertTrue(home.bannerRetry.exists, "dashboard.bannerRetry is missing")
        XCTAssertEqual(home.bannerRetry.label, "Retry")
        XCTAssertTrue(home.card(id: child).exists, "the saved data disappeared with the banner")

        home.bannerRetry.tap()
        XCTAssertTrue(home.waitUntilGone(home.bannerStale, timeout: 20), "the stale banner is still shown after Retry")
        XCTAssertTrue(home.card(id: child).exists)
    }

    // MARK: DSH-11 loading

    @MainActor
    func testDSH11_loading_skeletonThenContent() throws {
        let app = UITestLaunch.launchApp(fixture: "dashSlowLoad", now: Self.pinnedNow)
        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: "test@example.com", password: "Password123!")

        let home = DashboardHomeScreen(app: app)
        XCTAssertTrue(home.loading.waitForExistence(timeout: 15), "dashboard.loading (the skeleton) did not appear")
        XCTAssertFalse(home.loading.label.isEmpty, "the skeleton has no busy label for VoiceOver")
        XCTAssertFalse(home.card(id: child).exists, "content is shown while the request is held")

        XCTAssertTrue(home.card(id: child).waitForExistence(timeout: 30), "the content did not replace the skeleton")
        XCTAssertTrue(home.waitUntilGone(home.loading), "the skeleton is still shown with the content")
    }

    // MARK: DSH-12 view switch

    @MainActor
    func testDSH12_viewSwitch_detailedToCompactToRowsPersistsAcrossRelaunchAndResetReturnsToDetailed() throws {
        let home = launchDashboard(fixture: "standard")
        XCTAssertTrue(home.viewSwitchDetailed.exists && home.viewSwitchCompact.exists && home.viewSwitchRows.exists)
        XCTAssertTrue(home.viewSwitchDetailed.isSelected, "Detailed is not the default")
        XCTAssertTrue(home.card(id: child).exists)

        home.viewSwitchCompact.tap()
        XCTAssertTrue(home.viewSwitchCompact.isSelected, "Compact is not selected after tapping it")
        XCTAssertFalse(home.viewSwitchDetailed.isSelected)
        XCTAssertTrue(home.card(id: child).exists, "compact cards use dashboard.card.<id>")

        home.viewSwitchRows.tap()
        XCTAssertTrue(home.viewSwitchRows.isSelected, "Rows is not selected after tapping it")
        XCTAssertTrue(home.row(id: child).waitForExistence(timeout: 10), "rows use dashboard.row.<id>")
        XCTAssertTrue(home.waitUntilGone(home.card(id: child)), "a card is still shown in the Rows view")
        home.app.terminate()

        // Relaunch WITHOUT -uiTestResetState: the choice is remembered on the device.
        let kept = signInAndWait(app: UITestLaunch.relaunchKeepingState(fixture: "standard", now: Self.pinnedNow))
        XCTAssertTrue(kept.viewSwitchRows.waitForExistence(timeout: 10))
        XCTAssertTrue(kept.viewSwitchRows.isSelected, "the view setting was not remembered after a relaunch")
        XCTAssertTrue(kept.row(id: child).exists)
        kept.app.terminate()

        // A launch with the reset flag starts from the default again.
        let reset = launchDashboard(fixture: "standard")
        XCTAssertTrue(reset.viewSwitchDetailed.isSelected, "-uiTestResetState did not reset the view setting")
        XCTAssertTrue(reset.card(id: child).exists)
    }
}
