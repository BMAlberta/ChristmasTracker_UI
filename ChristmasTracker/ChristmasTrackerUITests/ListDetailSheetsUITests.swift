//
//  ListDetailSheetsUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-7 (mock lane, runs in Full, not pixel based): the List actions sheet, the Archive and Leave confirmation
//  sheets and the Members sheet of the real list detail screen, opened from the Dashboard. Personas:
//  - `mock-list-child` (standard): owner of a list for a child. Actions: Edit list, Members, Archive list.
//  - `mock-list-member` (standard): a member. Actions: Members, Leave list.
//  - `mock-list-viewer`, `mock-list-coowner`, the archived list (`allListScenarios`): viewer (Leave only), a
//    co-owner (owner-only note), an archived owner (no Archive row).
//  - `mock-list-shared` (`listMembers`): an owner list with a co-owner (Pat Sample) and members (Casey Member,
//    Jordan Sample); the first member Remove throws, the next answers.
//

import XCTest

final class ListDetailSheetsUITests: DashboardUITestCase {

    private let child = "mock-list-child"
    private let member = "mock-list-member"
    private let shared = "mock-list-shared"
    private let ids = UITestIdentifiers.Sheets.self

    // MARK: Helpers

    @MainActor
    private func openList(_ id: String, fixture: String = "standard")
        -> (home: DashboardHomeScreen, detail: ListDetailScreen) {
        let home = launchDashboard(fixture: fixture)
        let entry = home.entry(id: id)
        XCTAssertTrue(home.reveal(entry), "the entry of \(id) is not on the dashboard")
        // Scroll until the entry is on screen (the tap itself is asserted by the detail appearing).
        var swipes = 0
        while entry.frame.maxY > home.screenFrame.height - 140, swipes < 8 {
            home.app.swipeUp()
            swipes += 1
        }
        return (home, openListDetail(tapping: entry, app: home.app))
    }

    @MainActor
    private func openActions(_ detail: ListDetailScreen) {
        XCTAssertTrue(detail.menuButton.waitForExistence(timeout: 15), "list.menu is missing")
        detail.menuButton.tap()
        XCTAssertTrue(
            detail.app.staticTexts["List actions"].waitForExistence(timeout: 10), "the List actions sheet did not open"
        )
    }

    private func button(_ detail: ListDetailScreen, _ identifier: String) -> XCUIElement {
        detail.app.buttons[identifier]
    }

    /// The rows of the actions sheet that exist, in the order of the contract.
    private func rows(_ detail: ListDetailScreen) -> [String] {
        let all = [
            UITestIdentifiers.ListBody.menuEdit, UITestIdentifiers.ListBody.menuMembers,
            UITestIdentifiers.ListBody.menuArchive, UITestIdentifiers.ListBody.menuLeave
        ]
        return all.filter { detail.app.buttons[$0].exists }
    }

    // MARK: Actions sheet rows per persona

    @MainActor
    func testActions_ownerSeesEditMembersArchiveAndNoLeave() throws {
        let (_, detail) = openList(child)
        openActions(detail)
        XCTAssertEqual(rows(detail), ["menu.edit", "menu.members", "menu.archive"])
    }

    @MainActor
    func testActions_memberSeesMembersAndLeave() throws {
        let (_, detail) = openList(member)
        openActions(detail)
        XCTAssertEqual(rows(detail), ["menu.members", "menu.leave"])
    }

    @MainActor
    func testActions_viewerSeesLeaveOnly() throws {
        let (_, detail) = openList("mock-list-viewer", fixture: "allListScenarios")
        openActions(detail)
        XCTAssertEqual(rows(detail), ["menu.leave"])
    }

    /// KNOWN FLAKY (backlog B-5, the Save Password family): passes at `--workers 1`, can fail at the default worker
    /// count with "the archived lists screen did not open" (the system sheet swallows the tap on the archived link).
    /// Re-run it alone with `--workers 1`; no dismissal trick is kept.
    @MainActor
    func testActions_archivedListHasNoArchiveRow() throws {
        // `dashArchivedOnly`: the archived link is near the top, as in ArchivedListsUITests (in `allListScenarios` it
        // sits below the fold and the tap on it did not open the screen).
        let home = launchDashboard(fixture: "dashArchivedOnly")
        XCTAssertTrue(home.reveal(home.archived), "dashboard.archived is missing")
        home.archived.tap()
        let screen = ArchivedListsScreen(app: home.app)
        XCTAssertTrue(screen.waitUntilVisible(), "the archived lists screen did not open")
        let row = screen.row(id: "mock-list-archived")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the archived row is missing")
        let detail = openListDetail(tapping: row, app: home.app)
        openActions(detail)
        XCTAssertFalse(button(detail, UITestIdentifiers.ListBody.menuArchive).exists, "an archived list offers Archive list")
        XCTAssertTrue(button(detail, UITestIdentifiers.ListBody.menuMembers).exists, "Members is missing")
    }

    // MARK: Archive

    @MainActor
    func testArchive_confirmationNamesTheListAndSaysItCannotBeRestored_cancelChangesNothing() throws {
        let (_, detail) = openList(child)
        openActions(detail)
        button(detail, UITestIdentifiers.ListBody.menuArchive).tap()

        let title = detail.sheetElement(ids.archiveTitle)
        let message = detail.sheetElement(ids.archiveMessage)
        XCTAssertTrue(title.waitForExistence(timeout: 10), "the archive confirmation did not show")
        XCTAssertEqual(title.label, "Archive Tommy's Wishes?")
        let words = message.label.lowercased()
        XCTAssertTrue(
            words.contains("can't be restored") || words.contains("cannot be restored"), "message: \(message.label)"
        )
        XCTAssertTrue(button(detail, ids.archiveConfirm).exists, "the confirm button is missing")
        XCTAssertEqual(button(detail, ids.archiveConfirm).label, "Archive list")

        // Ruling: Cancel closes the whole sheet; it does not return to the actions sheet.
        button(detail, ids.archiveCancel).tap()
        XCTAssertTrue(detail.waitUntilGone(title), "the confirmation is still shown after Cancel")
        XCTAssertTrue(detail.root.exists, "the screen is gone after Cancel")
        XCTAssertTrue(detail.row(id: "mock-item-child-3").exists, "the list changed after Cancel")
    }

    @MainActor
    func testArchive_confirmArchivesAndReturnsToTheDashboard() throws {
        let (home, detail) = openList(child)
        openActions(detail)
        button(detail, UITestIdentifiers.ListBody.menuArchive).tap()
        XCTAssertTrue(detail.sheetElement(ids.archiveTitle).waitForExistence(timeout: 10))
        button(detail, ids.archiveConfirm).tap()
        XCTAssertTrue(detail.waitUntilGone(detail.root, timeout: 20), "the list detail is still shown after Archive")
        XCTAssertTrue(home.waitUntilLoaded(), "the Dashboard did not come back")
    }

    // MARK: Leave

    @MainActor
    func testLeave_confirmationNamesTheListAndConfirmLeavesAndReturns() throws {
        let (home, detail) = openList(member)
        openActions(detail)
        button(detail, UITestIdentifiers.ListBody.menuLeave).tap()
        let title = detail.sheetElement(ids.leaveTitle)
        XCTAssertTrue(title.waitForExistence(timeout: 10), "the leave confirmation did not show")
        XCTAssertEqual(title.label, "Leave Pat's Holiday List?")
        XCTAssertEqual(button(detail, ids.leaveConfirm).label, "Leave list")

        button(detail, ids.leaveConfirm).tap()
        XCTAssertTrue(detail.waitUntilGone(detail.root, timeout: 20), "the list detail is still shown after Leave")
        XCTAssertTrue(home.waitUntilLoaded(), "the Dashboard did not come back")
        XCTAssertTrue(home.waitUntilGone(home.entry(id: member), timeout: 20), "the left list is still on the Dashboard")
    }

    // MARK: Members sheet

    @MainActor
    private func openMembers(_ detail: ListDetailScreen) {
        openActions(detail)
        button(detail, UITestIdentifiers.ListBody.menuMembers).tap()
        XCTAssertTrue(
            button(detail, ids.membersClose).waitForExistence(timeout: 10), "the members sheet did not open"
        )
    }

    @MainActor
    func testMembers_ownerSeesRemoveOnTheCoOwnerRowAndAddAMember_closeDismisses() throws {
        let (_, detail) = openList(shared, fixture: "listMembers")
        openMembers(detail)
        XCTAssertTrue(detail.sheetElement(ids.membersRow(id: "mock-user-pat")).exists, "the co-owner row is missing")
        XCTAssertTrue(button(detail, "Remove Pat Sample as co-owner").exists, "the co-owner has no Remove")
        XCTAssertTrue(button(detail, "Remove Casey Member").exists, "a member has no Remove")
        XCTAssertTrue(button(detail, ids.membersAdd).exists, "Add a member is missing")
        XCTAssertFalse(detail.sheetElement(ids.membersOwnerNote).exists, "the owner sees the owner-only note")
        XCTAssertFalse(detail.sheetElement(UITestIdentifiers.ListDetail.Retired.leaveButton).exists, "the members sheet has Leave")
        XCTAssertFalse(detail.app.buttons["Leave list"].exists, "the members sheet has Leave")

        button(detail, ids.membersClose).tap()
        XCTAssertTrue(detail.waitUntilGone(button(detail, ids.membersClose)), "Close did not dismiss the sheet")
        XCTAssertTrue(detail.root.exists, "the screen is gone after Close")
    }

    @MainActor
    func testMembers_coOwnerSeesTheOwnerOnlyNoteAndNoCoOwnerRemove() throws {
        let (_, detail) = openList("mock-list-coowner", fixture: "allListScenarios")
        openMembers(detail)
        let note = detail.sheetElement(ids.membersOwnerNote)
        XCTAssertTrue(note.waitForExistence(timeout: 10), "the owner-only note is missing")
        XCTAssertEqual(note.label, "Only the owner can remove a co-owner.")
        let coOwnerRemoves = detail.app.buttons.matching(NSPredicate(format: "label CONTAINS 'as co-owner'"))
        XCTAssertEqual(coOwnerRemoves.count, 0, "a co-owner is offered Remove on the co-owner row")
        XCTAssertTrue(button(detail, ids.membersAdd).exists, "a co-owner who manages members has no Add a member")
    }

    @MainActor
    func testMembers_removeCoOwnerEndToEndThroughItsConfirmation() throws {
        let (_, detail) = openList(shared, fixture: "listMembers")
        openMembers(detail)
        button(detail, "Remove Pat Sample as co-owner").tap()
        XCTAssertTrue(
            detail.app.staticTexts["Remove Pat Sample as co-owner?"].waitForExistence(timeout: 10),
            "the co-owner confirmation did not show"
        )
        detail.app.buttons["Remove"].tap()
        XCTAssertTrue(
            detail.waitUntilGone(detail.sheetElement(ids.membersRow(id: "mock-user-pat")), timeout: 20),
            "the co-owner row is still shown after the removal"
        )
        XCTAssertTrue(button(detail, ids.membersClose).exists, "the sheet closed by itself")
        XCTAssertTrue(button(detail, "Remove Casey Member").exists, "the members changed")
    }

    @MainActor
    func testMembers_failedRemoveShowsTheBannerInsideTheOpenSheet() throws {
        let (_, detail) = openList(shared, fixture: "listMembers")
        openMembers(detail)
        button(detail, "Remove Casey Member").tap()
        XCTAssertTrue(
            detail.app.staticTexts["Remove Casey Member?"].waitForExistence(timeout: 10), "the member confirmation did not show"
        )
        detail.app.buttons["Remove"].tap()
        let banner = detail.sheetElement(ids.membersBanner)
        XCTAssertTrue(banner.waitForExistence(timeout: 20), "the failed Remove shows no banner inside the sheet")
        XCTAssertTrue(button(detail, ids.membersClose).exists, "the sheet is not open while the banner shows")
        XCTAssertTrue(detail.sheetElement(ids.membersRow(id: "mock-user-casey")).exists, "the failed Remove removed the row")
    }
}
