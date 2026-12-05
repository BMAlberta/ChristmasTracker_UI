//
//  DashboardUITestCase.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3: shared base of the dashboard UI test classes (no tests of its own). Launches the mock app
//  with a fixture and the pinned clock, signs in, and returns the page helper.
//

import XCTest

class DashboardUITestCase: XCTestCase {

    /// The pinned clock of every dashboard mock test: stable years, 40 days before Christmas.
    static let pinnedNow = "2031-11-15"
    static let pinnedYear = 2031

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    /// Launches in mock mode with `fixture`, signs in and waits for the dashboard content.
    @MainActor
    func launchDashboard(
        fixture: String,
        now: String = DashboardUITestCase.pinnedNow,
        dynamicType: String? = nil,
        appearance: String? = nil,
        resetState: Bool = true,
        systemContentSize: String? = nil,
        dashboardDensity: String? = nil
    ) -> DashboardHomeScreen {
        let app = UITestLaunch.launchApp(
            fixture: fixture, dynamicType: dynamicType, appearance: appearance, now: now, resetState: resetState,
            systemContentSize: systemContentSize, signedIn: true, dashboardDensity: dashboardDensity
        )
        return signInAndWait(app: app)
    }

    /// Signs in on an already launched app. After a relaunch without reset the sign-in screen may be
    /// skipped (a kept session): the bounded wait on the sign-in fields decides.
    @MainActor
    func signInAndWait(app: XCUIApplication) -> DashboardHomeScreen {
        let login = LoginScreen(app: app)
        // UIT-SP-1: a -uiTestSignedIn launch signs in by itself (no form, no "Save Password?" sheet).
        if !app.launchArguments.contains("-uiTestSignedIn"), login.waitUntilVisible() {
            login.signIn(email: "test@example.com", password: "Password123!")
        }
        let home = DashboardHomeScreen(app: app)
        XCTAssertTrue(home.waitUntilLoaded(), "The dashboard sentence did not appear after signing in")
        return home
    }

    /// LST1-6c: taps a dashboard card and waits for the list detail. Signed-in launches skip the login form, so no
    /// "Save Password?" sheet can cover the dashboard (UIT-SP-1).
    @MainActor
    func openListDetail(tapping card: XCUIElement, app: XCUIApplication) -> ListDetailScreen {
        card.tap()
        let detail = ListDetailScreen(app: app)
        XCTAssertTrue(detail.waitUntilVisible(timeout: 20), "the list detail screen did not appear")
        return detail
    }

    /// The days from `month`/`day` of `year` to 25 December of that year, in the Gregorian calendar.
    static func daysToChristmas(year: Int, month: Int, day: Int) -> Int {
        let calendar = Calendar(identifier: .gregorian)
        guard let from = calendar.date(from: DateComponents(year: year, month: month, day: day)),
              let christmas = calendar.date(from: DateComponents(year: year, month: 12, day: 25)),
              let days = calendar.dateComponents([.day], from: from, to: christmas).day
        else { return -1 }
        return days
    }
}
