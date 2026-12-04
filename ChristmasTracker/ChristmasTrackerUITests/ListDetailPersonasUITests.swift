//
//  ListDetailPersonasUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9 (mock lane, runs in Full; run it per class with `--only ListDetailPersonasUITests`): LST-19 for the
//  co-owner persona, and the roster fixtures that contain the signed-in user (`mock-test`, the id the mock sign-in
//  gives the test user), which the older fixtures never did:
//   - `mock-list-roster` (you own it; roster: Casey Member and you): no Remove on your own row;
//   - `mock-list-roster-co` (contrived: you are the CO-OWNER and the flags would show Remove on that row): the
//     co-owner row of the signed-in user carries no Remove (the isMe rule of the members sheet).
//

import XCTest

final class ListDetailPersonasUITests: ListDetailUITestCase {

    private let ids = UITestIdentifiers.Sheets.self

    @MainActor
    private func rows(_ detail: ListDetailScreen) -> [String] {
        let all = [
            UITestIdentifiers.ListBody.menuEdit, UITestIdentifiers.ListBody.menuMembers,
            UITestIdentifiers.ListBody.menuArchive, UITestIdentifiers.ListBody.menuLeave
        ]
        return all.filter { detail.app.buttons[$0].exists }
    }

    // MARK: LST-19 co-owner

    @MainActor
    func testLST19_coOwner_menuRowsFollowItsFlagsEditMembersArchiveNoLeave() throws {
        let (_, detail) = openList("mock-list-coowner", fixture: "allListScenarios")
        XCTAssertTrue(detail.row(id: "mock-item-coowner-1").waitForExistence(timeout: 15), "the item rows did not appear")
        XCTAssertEqual(detail.addButton.label, "Add item", "a blind co-owner's plus")
        openActions(detail)
        XCTAssertEqual(rows(detail), ["menu.edit", "menu.members", "menu.archive"])
    }

    // MARK: Roster with the signed-in user

    @MainActor
    func testMembers_rosterWithTheSignedInUserNeverOffersRemoveOnThem() throws {
        let (_, detail) = openList("mock-list-roster", fixture: "listScenarios")
        openMembers(detail)
        XCTAssertTrue(
            detail.sheetElement(ids.membersRow(id: MockIdentity.signedInUser)).waitForExistence(timeout: 10),
            "the row of the signed-in user is missing"
        )
        XCTAssertTrue(detail.app.buttons["Remove Casey Member"].exists, "another member has no Remove")
        XCTAssertTrue(detail.app.buttons["Remove Pat Sample as co-owner"].exists, "the co-owner has no Remove")
        let own = detail.app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "Remove Test User"))
        XCTAssertEqual(own.count, 0, "the signed-in user is offered Remove on their own row")
        XCTAssertTrue(detail.app.buttons[ids.membersAdd].exists, "Add a member is missing")
    }

    @MainActor
    func testMembers_coOwnerRowOfTheSignedInUserHasNoRemoveEvenWhenTheFlagsWouldShowOne() throws {
        let (_, detail) = openList("mock-list-roster-co", fixture: "listScenarios")
        openMembers(detail)
        XCTAssertTrue(
            detail.sheetElement(ids.membersRow(id: MockIdentity.signedInUser)).waitForExistence(timeout: 10),
            "the co-owner row of the signed-in user is missing"
        )
        let coOwnerRemoves = detail.app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "as co-owner"))
        XCTAssertEqual(coOwnerRemoves.count, 0, "the signed-in co-owner is offered Remove on their own row")
        XCTAssertTrue(detail.app.buttons["Remove Casey Member"].exists, "another member has no Remove")
    }
}

/// The ids the mock sign-in and the fixtures agree on.
private enum MockIdentity {
    /// `MockAuthenticationRepository.userId(forEmail: "test@example.com")`.
    static let signedInUser = "mock-test"
}
