//
//  E2EWriteListTests.swift
//  ChristmasTrackerUITests
//
//  UT2 (E2E lane, writes): a freshly registered user creates a list through the UI and sees it on the
//  dashboard. Needs the instance and E2E_REGISTRATION_CODE; skips (never fails) when either is missing.
//  The password, token and email are never printed or attached.
//

import XCTest

final class E2EWriteListTests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testNewUserCreatesListAndSeesItOnDashboard() async throws {
        let environment = try await E2EEnvironment.skipUnlessRegistrable()
        let api = E2EAPI(baseURL: environment.baseURL)
        let user = try await E2EUser.register(api: api, registrationCode: environment.registrationCode)
        let listName = "UT2 list \(UUID().uuidString.prefix(8))"

        let app = UITestLaunch.launchE2EApp(baseURL: environment.baseURL)
        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: user.email, password: user.password)

        let dashboard = DashboardScreen(app: app)
        XCTAssertTrue(dashboard.waitUntilVisible(), "The lists screen did not appear after signing in")
        XCTAssertTrue(dashboard.newListButton.waitForExistence(timeout: 15), "The new list button is not shown")
        dashboard.newListButton.tap()

        let create = CreateListScreen(app: app)
        XCTAssertTrue(create.waitUntilVisible(), "The New List sheet did not appear")
        create.create(name: listName)
        XCTAssertTrue(create.waitUntilGone(), "The New List sheet did not close after creating")

        let lists = try await api.lists(session: user.session)
        let created = try XCTUnwrap(
            lists.first(where: { $0.name == listName }),
            "The server does not list the list created through the UI: \(listName)"
        )
        XCTAssertTrue(
            dashboard.listRow(id: created.id).waitForExistence(timeout: 20),
            "The new list row (dashboard.listRow.<id>) is not shown on the dashboard"
        )
    }
}
