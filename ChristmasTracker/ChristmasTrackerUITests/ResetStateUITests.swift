//
//  ResetStateUITests.swift
//  ChristmasTrackerUITests
//
//  UT1b fix round: `-uiTestResetState` end to end. Mock sign-in does not persist a session across
//  launches, so the relaunch assertion cannot prove the reset by itself; it guards that a relaunch
//  with the reset flag always starts at the sign-in screen.
//

import XCTest

final class ResetStateUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testResetStateStartsSignedOut() throws {
        let first = UITestLaunch.launchApp()
        let login = LoginScreen(app: first)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: "test@example.com", password: "Password123!")
        XCTAssertTrue(
            DashboardHomeScreen(app: first).root.waitForExistence(timeout: 15),
            "The lists screen did not appear after signing in"
        )
        first.terminate()

        // baseArguments include -uiTestResetState.
        let second = UITestLaunch.launchApp()
        XCTAssertTrue(LoginScreen(app: second).waitUntilVisible(), "The sign-in screen did not appear after a reset relaunch")
        XCTAssertFalse(DashboardHomeScreen(app: second).root.exists, "The lists screen is shown after a reset relaunch")
    }
}
