//
//  ListDetailFailuresUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9 (mock lane, runs in Full; run it per class with `--only ListDetailFailuresUITests`): the failed actions
//  of the list screen. Fixtures: `listMembers` (the first member Remove throws) and `listActionErrors` (the same,
//  and the first co-owner removal and the first Archive throw too; the first Leave is the first member removal).
//  Each test starts a fresh app, so each one meets the first scripted failure of its kind.
//   - Try Again from the banner INSIDE the open Members sheet after a failed member Remove;
//   - a failed co-owner removal (banner in the sheet, row kept, Try Again removes it);
//   - a failed Archive and a failed Leave: the banner is on the screen after the confirmation sheet closes, the
//     screen stays, and Try Again finishes the action.
//

import XCTest

final class ListDetailFailuresUITests: ListDetailUITestCase {

    private let shared = "mock-list-shared"
    private let ids = UITestIdentifiers.Sheets.self

    private func button(_ detail: ListDetailScreen, _ identifier: String) -> XCUIElement {
        detail.app.buttons[identifier]
    }

    // MARK: Members sheet

    @MainActor
    func testMembers_tryAgainInTheSheetBannerRetriesTheFailedRemove() throws {
        let (_, detail) = openList(shared, fixture: "listMembers")
        openMembers(detail)
        button(detail, "Remove Casey Member").tap()
        XCTAssertTrue(detail.app.staticTexts["Remove Casey Member?"].waitForExistence(timeout: 10), "no confirmation")
        detail.app.buttons["Remove"].tap()
        let banner = detail.sheetElement(ids.membersBanner)
        XCTAssertTrue(banner.waitForExistence(timeout: 20), "the failed Remove shows no banner inside the sheet")
        XCTAssertTrue(detail.sheetElement(ids.membersRow(id: "mock-user-casey")).exists, "the failed Remove removed the row")
        XCTAssertTrue(detail.actionRetry.exists, "the in-sheet banner has no Retry")

        detail.actionRetry.tap()
        XCTAssertTrue(
            detail.waitUntilGone(detail.sheetElement(ids.membersRow(id: "mock-user-casey")), timeout: 20),
            "Try Again did not remove the member"
        )
        XCTAssertTrue(detail.waitUntilGone(banner), "the banner is still shown after Try Again succeeded")
        XCTAssertTrue(button(detail, ids.membersClose).exists, "the sheet closed by itself")
        XCTAssertTrue(button(detail, "Remove Pat Sample as co-owner").exists, "the co-owner row changed")
    }

    @MainActor
    func testMembers_failedCoOwnerRemovalKeepsTheRowShowsTheBannerAndTryAgainRemoves() throws {
        let (_, detail) = openList(shared, fixture: "listActionErrors")
        openMembers(detail)
        button(detail, "Remove Pat Sample as co-owner").tap()
        XCTAssertTrue(
            detail.app.staticTexts["Remove Pat Sample as co-owner?"].waitForExistence(timeout: 10),
            "the co-owner confirmation did not show"
        )
        detail.app.buttons["Remove"].tap()
        let banner = detail.sheetElement(ids.membersBanner)
        XCTAssertTrue(banner.waitForExistence(timeout: 20), "the failed co-owner removal shows no banner")
        XCTAssertTrue(detail.sheetElement(ids.membersRow(id: "mock-user-pat")).exists, "the failed removal removed the co-owner row")
        XCTAssertTrue(button(detail, ids.membersClose).exists, "the sheet closed on a failed removal")

        detail.actionRetry.tap()
        XCTAssertTrue(
            detail.waitUntilGone(detail.sheetElement(ids.membersRow(id: "mock-user-pat")), timeout: 20),
            "Try Again did not remove the co-owner"
        )
        XCTAssertTrue(detail.waitUntilGone(banner), "the banner is still shown after Try Again succeeded")
        XCTAssertTrue(button(detail, "Remove Casey Member").exists, "the members changed")
    }

    // MARK: Archive and Leave

    @MainActor
    func testArchive_failedShowsTheBannerOnTheScreenAndTryAgainArchives() throws {
        let (home, detail) = openList("mock-list-child", fixture: "listActionErrors")
        openActions(detail)
        button(detail, UITestIdentifiers.ListBody.menuArchive).tap()
        XCTAssertTrue(detail.sheetElement(ids.archiveTitle).waitForExistence(timeout: 10), "the archive confirmation did not show")
        button(detail, ids.archiveConfirm).tap()

        XCTAssertTrue(detail.serverErrorMessage.waitForExistence(timeout: 20), "the failed Archive shows no banner")
        XCTAssertTrue(detail.waitUntilGone(detail.sheetElement(ids.archiveTitle)), "the confirmation is still shown")
        XCTAssertTrue(detail.root.exists, "the screen is gone after a failed Archive")
        XCTAssertTrue(detail.row(id: "mock-item-child-3").exists, "the list changed after a failed Archive")
        XCTAssertTrue(detail.actionRetry.exists, "the banner has no Retry")

        detail.actionRetry.tap()
        XCTAssertTrue(detail.waitUntilGone(detail.root, timeout: 20), "Try Again did not archive the list")
        XCTAssertTrue(home.waitUntilLoaded(), "the Dashboard did not come back")
    }

    @MainActor
    func testLeave_failedShowsTheBannerOnTheScreenAndTryAgainLeaves() throws {
        let (home, detail) = openList("mock-list-member", fixture: "listActionErrors")
        openActions(detail)
        button(detail, UITestIdentifiers.ListBody.menuLeave).tap()
        XCTAssertTrue(detail.sheetElement(ids.leaveTitle).waitForExistence(timeout: 10), "the leave confirmation did not show")
        button(detail, ids.leaveConfirm).tap()

        XCTAssertTrue(detail.serverErrorMessage.waitForExistence(timeout: 20), "the failed Leave shows no banner")
        XCTAssertTrue(detail.waitUntilGone(detail.sheetElement(ids.leaveTitle)), "the confirmation is still shown")
        XCTAssertTrue(detail.root.exists, "the screen is gone after a failed Leave")
        XCTAssertTrue(detail.actionRetry.exists, "the banner has no Retry")

        detail.actionRetry.tap()
        XCTAssertTrue(detail.waitUntilGone(detail.root, timeout: 20), "Try Again did not leave the list")
        XCTAssertTrue(home.waitUntilLoaded(), "the Dashboard did not come back")
        XCTAssertTrue(home.waitUntilGone(home.entry(id: "mock-list-member"), timeout: 20), "the left list is still on the Dashboard")
    }
}
