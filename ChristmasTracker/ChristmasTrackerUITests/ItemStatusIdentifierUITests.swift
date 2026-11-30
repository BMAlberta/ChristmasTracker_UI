//
//  ItemStatusIdentifierUITests.swift
//  ChristmasTrackerUITests
//
//  UT2 follow-up: positive control for the E2E absence checks. The E2E viewer test asserts that
//  `listDetail.itemStatus` and `listDetail.purchaseCount` do NOT exist for a viewer. That is only
//  meaningful if those identifiers do surface when gift activity is visible. Mock mode, no server.
//

import XCTest

final class ItemStatusIdentifierUITests: XCTestCase {

    /// "Pat's Holiday List" in the mock data (MockListRepository.memberList): the signed-in user is a
    /// member and not the recipient, so canSeeGiftActivity is true, and it has a purchased item.
    /// The UI test target cannot import the app's constants, so the id is a literal; the row is found
    /// by its per-list identifier `dashboard.card.<id>` (Detailed cards, the S4 default).
    private static let giftActivityListId = "mock-list-member"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testGiftActivityListShowsStatusMarkersAndPurchaseCounts() throws {
        let app = UITestLaunch.launchApp()

        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: "test@example.com", password: "Password123!")

        let home = DashboardHomeScreen(app: app)
        XCTAssertTrue(home.root.waitForExistence(timeout: 15), "The lists screen did not appear after signing in")
        let card = home.card(id: Self.giftActivityListId)
        XCTAssertTrue(card.waitForExistence(timeout: 25), "The mock member list card is not shown")
        card.tap()

        let detail = ListDetailScreen(app: app)
        XCTAssertTrue(detail.waitUntilVisible(), "The list detail screen did not appear")

        let firstMarker = detail.itemStatusMarkers.firstMatch
        XCTAssertTrue(firstMarker.waitForExistence(timeout: 15),
                      "No listDetail.itemStatus element surfaced for a list with visible gift activity")
        XCTAssertGreaterThanOrEqual(detail.itemStatusMarkers.count, 1)
        XCTAssertTrue(detail.purchaseCount.waitForExistence(timeout: 15),
                      "listDetail.purchaseCount did not surface for a list with visible gift activity")
    }
}
