//
//  FullErrorReachabilityUITests.swift
//  ChristmasTrackerUITests
//
//  ERR1-E3 follow-up: at the largest Dynamic Type size (accessibility5) the Retry button of the full-error
//  state must be reachable by a user: scrolling brings it on screen (hittable) and a tap recovers. The
//  screenshots cannot prove that, so this settles it. In Dashboard.xctestplan (and Full, which skips only
//  the screenshot packs); NOT in Screenshots.
//
//  Contract used (all existing, no new identifiers):
//  - dashFullError / childrenFullError fixtures: the first load fails, the next answers.
//  - Dashboard: `dashboard.error` (the state), button titled "Retry"; recovery shows `dashboard.card.<id>`.
//  - Children: no identifier. The state is found by its label ("Couldn't load your children"), the button
//    by its title "Retry"; recovery = the state and the Retry button are gone and the List has at least one
//    cell (a child row or the empty-state row; neither has an identifier).
//
//  Scrolling is bounded: at most `maxSwipes` swipes up on the app, checking `isHittable` before each.
//

import XCTest

final class FullErrorReachabilityUITests: DashboardUITestCase {

    private static let maxSwipes = 5
    private let child = "mock-list-child"

    /// Swipes up (at most `maxSwipes`) until `element` exists and is hittable. Returns whether it is.
    @MainActor
    private func scrollToHittable(_ element: XCUIElement, in app: XCUIApplication) -> Bool {
        var swipes = 0
        while !(element.exists && element.isHittable), swipes < Self.maxSwipes {
            app.swipeUp()
            swipes += 1
        }
        return element.exists && element.isHittable
    }

    /// POLISH1-1: Retry is 48 points tall (the design says 48, the old state pinned 44) and, once scrolled
    /// into view, sits fully above the tab bar (the bottom inset keeps it clear).
    @MainActor
    private func assertRetryMetrics(_ retry: XCUIElement, in app: XCUIApplication) {
        XCTAssertGreaterThanOrEqual(retry.frame.height, 48, "Retry is shorter than 48 points")
        // Scroll to the end (the swipe that made Retry hittable may stop just short of it).
        for _ in 0..<2 { app.swipeUp() }
        let tabBar = app.tabBars.firstMatch
        if tabBar.exists {
            XCTAssertLessThanOrEqual(retry.frame.maxY, tabBar.frame.minY, "Retry overlaps the tab bar")
        }
    }

    @MainActor
    func testRetryReachableAtAccessibility5_dashboard() throws {
        let app = UITestLaunch.launchApp(
            fixture: "dashFullError", dynamicType: "accessibility5", now: Self.pinnedNow
        )
        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: "test@example.com", password: "Password123!")

        let home = DashboardHomeScreen(app: app)
        XCTAssertTrue(home.fullError.waitForExistence(timeout: 20), "dashboard.error did not appear")
        let retry = home.fullErrorRetry
        XCTAssertTrue(
            scrollToHittable(retry, in: app),
            "Retry is not hittable after \(Self.maxSwipes) swipes up at accessibility5 (Dashboard)"
        )

        assertRetryMetrics(retry, in: app)

        retry.tap()
        XCTAssertTrue(home.card(id: child).waitForExistence(timeout: 20), "Retry did not load the lists")
        XCTAssertTrue(home.waitUntilGone(home.fullError, timeout: 20), "the full-error state is still shown after Retry")
    }

    @MainActor
    func testRetryReachableAtAccessibility5_children() throws {
        let home = launchDashboard(fixture: "childrenFullError", dynamicType: "accessibility5")
        let app = home.app

        // Profile tab, then the Children row (scrolling when large type pushes it off screen).
        let profileTab = app.tabBars.buttons["Profile"]
        XCTAssertTrue(profileTab.waitForExistence(timeout: 10), "the Profile tab is missing")
        profileTab.tap()
        let row = app.descendants(matching: .any)["profile.childrenRow"]
        XCTAssertTrue(row.waitForExistence(timeout: 10), "profile.childrenRow is missing")
        XCTAssertTrue(home.scrollUntilHittable(row, maxSwipes: 8), "profile.childrenRow is not reachable")
        row.tap()

        let error = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", "Couldn't load your children"))
            .firstMatch
        XCTAssertTrue(error.waitForExistence(timeout: 20), "the Children full-error state did not appear")
        let retry = app.buttons["Retry"]
        XCTAssertTrue(
            scrollToHittable(retry, in: app),
            "Retry is not hittable after \(Self.maxSwipes) swipes up at accessibility5 (Children)"
        )

        assertRetryMetrics(retry, in: app)

        retry.tap()
        XCTAssertTrue(home.waitUntilGone(error, timeout: 20), "the Children full-error state is still shown after Retry")
        XCTAssertTrue(home.waitUntilGone(retry, timeout: 5), "the Retry button is still shown after Retry")
        XCTAssertTrue(
            app.cells.firstMatch.waitForExistence(timeout: 10),
            "after Retry the Children list shows neither a child row nor the empty state"
        )
    }
}
