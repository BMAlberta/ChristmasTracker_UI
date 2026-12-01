//
//  DashboardFullErrorUITests.swift
//  ChristmasTrackerUITests
//
//  ERR1-E2 (mock lane, red until the dashboard migrates): a failed first load with nothing to show
//  renders the one full-error state (FullErrorStateView), not the old InlineErrorBanner.
//
//  Contract used:
//  - dashFullError (NEW MockFixture case, to be added by the implementer): the list repository
//    throws on the first call and answers on the second (`fetchListsScript: [false, true]`).
//  - `dashboard.error` carries the title, message and "Nothing was lost" in its label; the button is
//    titled "Retry"; the old "Try Again" button is gone.
//
//  The dashboard sentence never appears while the load fails, so this test signs in by hand instead
//  of using launchDashboard (which waits for the sentence).
//

import XCTest

final class DashboardFullErrorUITests: DashboardUITestCase {

    private let child = "mock-list-child"

    @MainActor
    func testERR1_dashboard_failedFirstLoadShowsFullErrorStateAndRetryRecovers() throws {
        let app = UITestLaunch.launchApp(fixture: "dashFullError", now: Self.pinnedNow)
        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: "test@example.com", password: "Password123!")

        let home = DashboardHomeScreen(app: app)
        XCTAssertTrue(home.fullError.waitForExistence(timeout: 20), "dashboard.error (the full-error state) did not appear")
        XCTAssertTrue(home.fullError.label.contains("Couldn't load your lists"), "title: \(home.fullError.label)")
        XCTAssertTrue(home.fullError.label.contains("Nothing was lost"), "reassurance: \(home.fullError.label)")
        XCTAssertTrue(home.fullErrorRetry.exists, "the Retry button is missing")
        XCTAssertFalse(home.oldTryAgain.exists, "the old Try Again banner button is still shown")
        XCTAssertFalse(home.card(id: child).exists, "content is shown with the full error")

        home.fullErrorRetry.tap()
        XCTAssertTrue(home.card(id: child).waitForExistence(timeout: 20), "Retry did not load the lists")
        XCTAssertTrue(home.waitUntilGone(home.fullError, timeout: 20), "the full-error state is still shown after Retry")
    }
}
