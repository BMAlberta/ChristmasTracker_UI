//
//  ItemStatusIdentifierUITests.swift
//  ChristmasTrackerUITests
//
//  UT2 follow-up, migrated in LST1-6c: positive control for the E2E absence checks. The E2E viewer test asserts
//  that no `list.stat.*` cell and no state word in an item row label exist for a viewer. That is only meaningful
//  if they do surface when gift activity is visible. The old `listDetail.itemStatus` marker and
//  `listDetail.purchaseCount` card are retired: the state words are now read from the label of `list.item.<id>`
//  (the pill is not queryable, spec 10) and the counts are the `list.stat.*` cells. Mock mode, no server.
//

import XCTest

final class ItemStatusIdentifierUITests: DashboardUITestCase {

    /// "Pat's Holiday List" in the mock data (MockListRepository.memberList): the signed-in user is a
    /// member and not the recipient, so canSeeGiftActivity is true. Its items: Garden Gloves (available) and
    /// Cookbook (bought by the signed-in user). The UI test target cannot import the app's constants, so the
    /// ids are literals.
    private static let giftActivityListId = "mock-list-member"
    private static let availableItemId = "mock-item-member-1"
    private static let boughtItemId = "mock-item-member-2"

    @MainActor
    func testGiftActivityListShowsStateWordsAndStatCells() throws {
        let home = launchDashboard(fixture: "standard")
        let card = home.card(id: Self.giftActivityListId)
        XCTAssertTrue(card.waitForExistence(timeout: 25), "The mock member list card is not shown")
        let detail = openListDetail(tapping: card, app: home.app)

        let available = detail.row(id: Self.availableItemId)
        XCTAssertTrue(available.waitForExistence(timeout: 15), "The available item row did not surface")
        XCTAssertTrue(available.label.hasSuffix("Available."), "Row label: \(available.label)")
        let bought = detail.row(id: Self.boughtItemId)
        XCTAssertTrue(bought.waitForExistence(timeout: 15), "The bought item row did not surface")
        XCTAssertTrue(bought.label.hasSuffix("Bought by you."), "Row label: \(bought.label)")
        XCTAssertTrue(detail.statBought.waitForExistence(timeout: 15),
                      "list.stat.bought did not surface for a list with visible gift activity")
        XCTAssertEqual(detail.retiredElements.count, 0, "an identifier of the old list detail screen is shown")
    }
}
