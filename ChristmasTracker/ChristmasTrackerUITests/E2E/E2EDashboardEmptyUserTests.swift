//
//  E2EDashboardEmptyUserTests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3 (E2E lane B, writes, red until S4/S5): DSH-9. A freshly registered user has no lists, sees
//  the rule 1 sentence, and the Create a list button opens the form. Needs the instance AND
//  E2E_REGISTRATION_CODE; skips (never fails) when either is missing. Never prints credentials.
//  (local-development.md section 8: a public list is not returned to non-members, so a new user has
//  no lists and rule 1 holds.)
//

import XCTest

final class E2EDashboardEmptyUserTests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testDSH9_empty_newUserSeesRule1AndCreateAListOpensTheForm() async throws {
        let environment = try await E2EEnvironment.skipUnlessRegistrable()
        let api = E2EAPI(baseURL: environment.baseURL)
        let user = try await E2EUser.register(api: api, registrationCode: environment.registrationCode)

        let app = UITestLaunch.launchE2EApp(baseURL: environment.baseURL)
        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: user.email, password: user.password)

        let home = DashboardHomeScreen(app: app)
        XCTAssertTrue(home.waitUntilLoaded(timeout: 40), "The dashboard did not load after signing in")
        XCTAssertTrue(home.sentence.label.contains("Let's start your first list"), "sentence: \(home.sentence.label)")
        XCTAssertEqual(home.entries.count, 0, "a new user sees list entries")

        XCTAssertTrue(home.emptyCreate.waitForExistence(timeout: 15), "the Create a list button is missing")
        home.emptyCreate.tap()
        XCTAssertTrue(CreateListScreen(app: app).waitUntilVisible(), "The Create list form did not open")
    }
}
