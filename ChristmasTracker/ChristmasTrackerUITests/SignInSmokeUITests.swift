//
//  SignInSmokeUITests.swift
//  ChristmasTrackerUITests
//
//  UT1b: the smoke test of the UI test foundation. Mock mode, no server: any email and password sign in
//  (only fail@example.com, fail@test.invalid and expired@test.invalid are refused by the mock).
//

import XCTest

final class SignInSmokeUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testSignInShowsLists() throws {
        let app = UITestLaunch.launchApp()

        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")

        login.signIn(email: "test@example.com", password: "Password123!")

        let dashboard = DashboardScreen(app: app)
        XCTAssertTrue(dashboard.waitUntilVisible(), "The lists screen did not appear after signing in")
        XCTAssertTrue(dashboard.segmentPicker.exists)
        XCTAssertTrue(login.waitUntilGone(), "The sign-in fields are still shown after signing in")
        XCTAssertTrue(dashboard.waitForListRow(), "No mock list row (dashboard.listRow) is shown on the lists screen")
    }
}
