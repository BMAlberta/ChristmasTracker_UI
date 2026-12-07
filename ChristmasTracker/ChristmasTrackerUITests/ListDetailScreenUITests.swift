//
//  ListDetailScreenUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-6c (mock lane, runs in Full): the REAL wired list detail screen, opened from the Dashboard with the
//  standard mock fixture and its personas. Not pixel based. Personas (see MockListRepository and
//  MockItemRepository):
//  - `mock-list-child`: the signed-in user owns a list for a child. Sighted: header, sentence, stat cells, an
//    open group (Picture Book partly bought, Building Blocks open), a bought group (Toy Rocket) and a
//    surprises group (Surprise Scooter). Menu: Edit list, Members, Archive list (no Leave).
//  - `mock-list-member`: a member of someone else's list. Menu: Members and Leave list (no Edit, no Archive).
//  - `mock-list-self`: the recipient's own list. Blind: no Buy, no cells, no state words.
//  The stale banner reuses the `dashStale` fixture, whose list repository also scripts the detail fetch:
//  the launch load answers, the pull to refresh throws, Retry answers.
//

import XCTest

final class ListDetailScreenUITests: DashboardUITestCase {

    private let child = "mock-list-child"
    private let member = "mock-list-member"
    private let own = "mock-list-self"
    private let openItem = "mock-item-child-3"        // Building Blocks, available
    private let partialItem = "mock-item-child-2"     // Picture Book, partly bought
    private let boughtItem = "mock-item-child-1"      // Toy Rocket, bought
    private let surpriseItem = "mock-item-child-4"    // Surprise Scooter, surprise

    // MARK: Helpers

    @MainActor
    private func openList(_ id: String, fixture: String = "standard", resetState: Bool = true)
        -> (home: DashboardHomeScreen, detail: ListDetailScreen) {
        let home = launchDashboard(fixture: fixture, resetState: resetState)
        return (home, openList(id, from: home))
    }

    @MainActor
    private func openList(_ id: String, from home: DashboardHomeScreen) -> ListDetailScreen {
        let card = home.card(id: id)
        XCTAssertTrue(home.reveal(card), "the card of \(id) is not on the dashboard")
        // Scroll until the card is on screen. The first test of a run reports a visible card as not hittable (the
        // same screen taps fine, as DSH-15 does), so the result is not asserted; the tap below is.
        var swipes = 0
        while card.frame.maxY > home.screenFrame.height - 140, swipes < 8 {
            home.app.swipeUp()
            swipes += 1
        }
        return openListDetail(tapping: card, app: home.app)
    }

    // MARK: Header, sentence, groups, back

    @MainActor
    func testOwner_headerSentenceGroupsStatCellsAndBackToTheDashboard() throws {
        let (home, detail) = openList(child)
        XCTAssertTrue(detail.header.waitForExistence(timeout: 15), "list.header is missing")
        XCTAssertTrue(detail.sentence.exists, "list.sentence is missing")
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 15), "the item rows did not appear")
        XCTAssertTrue(detail.statBought.exists, "list.stat.bought is missing for a sighted list")
        XCTAssertGreaterThanOrEqual(detail.groups.count, 3, "expected the open, bought and surprises groups")
        for group in ["open", "bought", "surprises"] {
            XCTAssertTrue(
                detail.app.descendants(matching: .any)[UITestIdentifiers.ListBody.groupPrefix + "." + group].exists,
                "list.group.\(group) is missing"
            )
        }
        XCTAssertEqual(detail.retiredElements.count, 0, "an identifier of the old screen is shown")
        XCTAssertFalse(detail.app.navigationBars["List Details"].exists, "the system navigation bar is shown")

        detail.backButton.tap()
        XCTAssertTrue(home.card(id: child).waitForExistence(timeout: 15), "back did not return to the Dashboard")
        XCTAssertFalse(detail.root.exists, "the list detail is still shown after back")
    }

    // MARK: Item and plus

    @MainActor
    func testTappingAnItemOpensItemDetail() throws {
        let (_, detail) = openList(child)
        let row = detail.row(id: openItem)
        XCTAssertTrue(row.waitForExistence(timeout: 15))
        row.tap()
        XCTAssertTrue(
            detail.app.navigationBars["Item Details"].waitForExistence(timeout: 15),
            "tapping an item did not open Item detail"
        )
    }

    @MainActor
    func testPlusOpensAddItem() throws {
        let (_, detail) = openList(child)
        XCTAssertTrue(detail.addButton.waitForExistence(timeout: 15), "list.add is missing for an owner")
        XCTAssertEqual(detail.addButton.label, "Add item")
        detail.addButton.tap()
        let nameField = detail.app.descendants(matching: .any)[UITestIdentifiers.ItemAdd.nameField]
        XCTAssertTrue(nameField.waitForExistence(timeout: 15), "plus did not open Add item")
    }

    // MARK: Menu

    @MainActor
    func testMenu_ownerOffersEditMembersAndArchiveOnly() throws {
        let (_, detail) = openList(child)
        XCTAssertTrue(detail.menuButton.waitForExistence(timeout: 15), "list.menu is missing for an owner")
        detail.menuButton.tap()
        let app = detail.app
        XCTAssertTrue(app.buttons[UITestIdentifiers.ListBody.menuEdit].waitForExistence(timeout: 10), "Edit list is missing")
        XCTAssertTrue(app.buttons[UITestIdentifiers.ListBody.menuMembers].exists, "Members is missing")
        XCTAssertTrue(app.buttons[UITestIdentifiers.ListBody.menuArchive].exists, "Archive list is missing")
        XCTAssertFalse(app.buttons[UITestIdentifiers.ListBody.menuLeave].exists, "an owner is offered Leave list")

        // Members opens the members sheet (LST1-7: its own view; "Add a member" is `members.add`).
        app.buttons[UITestIdentifiers.ListBody.menuMembers].tap()
        XCTAssertTrue(
            app.buttons[UITestIdentifiers.Sheets.membersAdd].waitForExistence(timeout: 10), "the members sheet did not open"
        )
        XCTAssertTrue(app.staticTexts["Members"].exists, "the members sheet has no title")
    }

    @MainActor
    func testMenu_memberOffersMembersAndLeaveOnly() throws {
        let (_, detail) = openList(member)
        XCTAssertTrue(detail.menuButton.waitForExistence(timeout: 15), "list.menu is missing for a member")
        detail.menuButton.tap()
        let app = detail.app
        XCTAssertTrue(app.buttons[UITestIdentifiers.ListBody.menuMembers].waitForExistence(timeout: 10), "Members is missing")
        XCTAssertTrue(app.buttons[UITestIdentifiers.ListBody.menuLeave].exists, "Leave list is missing")
        XCTAssertFalse(app.buttons[UITestIdentifiers.ListBody.menuEdit].exists, "a member is offered Edit list")
        XCTAssertFalse(app.buttons[UITestIdentifiers.ListBody.menuArchive].exists, "a member is offered Archive list")
    }

    @MainActor
    func testMenu_editListOpensTheEditSheet() throws {
        let (_, detail) = openList(child)
        XCTAssertTrue(detail.menuButton.waitForExistence(timeout: 15))
        detail.menuButton.tap()
        let edit = detail.app.buttons[UITestIdentifiers.ListBody.menuEdit]
        XCTAssertTrue(edit.waitForExistence(timeout: 10), "Edit list is missing")
        edit.tap()
        XCTAssertTrue(detail.app.navigationBars["Edit List"].waitForExistence(timeout: 10), "the Edit list sheet did not open")
    }

    @MainActor
    func testMenu_archiveShowsItsConfirmationAndCancelChangesNothing() throws {
        let (_, detail) = openList(child)
        XCTAssertTrue(detail.menuButton.waitForExistence(timeout: 15))
        detail.menuButton.tap()
        let archive = detail.app.buttons[UITestIdentifiers.ListBody.menuArchive]
        XCTAssertTrue(archive.waitForExistence(timeout: 10), "Archive list is missing")
        archive.tap()
        // LST1-7: the confirmation is a sheet (not a dialog) that names the list; Cancel is a plain button in it.
        let title = detail.sheetElement(UITestIdentifiers.Sheets.archiveTitle)
        XCTAssertTrue(title.waitForExistence(timeout: 10), "the archive confirmation did not show")
        XCTAssertEqual(title.label, "Archive Tommy's Wishes?")
        detail.app.buttons[UITestIdentifiers.Sheets.archiveCancel].tap()
        XCTAssertTrue(detail.waitUntilGone(title), "the confirmation is still shown")
        XCTAssertTrue(detail.root.exists, "the list is gone after cancelling the archive")
        XCTAssertTrue(detail.row(id: openItem).exists, "the list's items changed")
    }

    // MARK: Items failed to load (F1)

    @MainActor
    func testItemsLoadFailure_isNotAnEmptyListAndTryAgainRecovers() throws {
        let (_, detail) = openList(child, fixture: "listItemsError")
        let unavailable = detail.app.descendants(matching: .any)["list.itemsUnavailable"]
        XCTAssertTrue(unavailable.waitForExistence(timeout: 20), "the items-unavailable card did not show")
        XCTAssertTrue(detail.header.exists, "the header is missing")
        XCTAssertTrue(detail.app.descendants(matching: .any)["list.title"].exists, "the title is missing")
        XCTAssertFalse(detail.app.descendants(matching: .any)["list.empty"].exists, "the empty card claims the list is empty")
        XCTAssertFalse(detail.sentence.exists, "the zero-item sentence is shown")
        XCTAssertEqual(detail.statCells.count, 0, "stat cells are shown without items")
        XCTAssertTrue(detail.bannerRetry.exists, "the banner has no Retry")

        detail.bannerRetry.tap()
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 20), "Retry did not load the items")
        XCTAssertTrue(detail.waitUntilGone(unavailable), "the unavailable card is still shown")
        XCTAssertTrue(detail.sentence.exists, "the sentence did not come back")
    }

    @MainActor
    func testItemsLoadFailure_bannerSaysCouldntLoadTheItemsAndNothingSaysPullDown() throws {
        let (_, detail) = openList(child, fixture: "listItemsError")
        XCTAssertTrue(detail.itemsUnavailable.waitForExistence(timeout: 20), "the items-unavailable card did not show")
        XCTAssertTrue(detail.bannerStale.waitForExistence(timeout: 10), "the banner did not show")
        XCTAssertTrue(detail.bannerStale.label.contains("Couldn't load the items."), "banner: \(detail.bannerStale.label)")
        XCTAssertFalse(detail.bannerStale.label.contains("Showing saved data"), "the banner claims saved data")
        XCTAssertEqual(detail.bannerRetry.label, "Retry")
        let pullDown = NSPredicate(format: "label CONTAINS[c] 'Pull down' OR identifier CONTAINS[c] 'Pull down'")
        XCTAssertEqual(detail.app.descendants(matching: .any).matching(pullDown).count, 0, "something says Pull down")
    }

    @MainActor
    func testItemsLoadFailure_bannerHasRetryAndNoDismiss() throws {
        let (_, detail) = openList(child, fixture: "listItemsError")
        XCTAssertTrue(detail.itemsUnavailable.waitForExistence(timeout: 20), "the items-unavailable card did not show")
        XCTAssertTrue(detail.bannerRetry.waitForExistence(timeout: 10), "the banner has no Retry")
        XCTAssertEqual(detail.bannerRetry.label, "Retry")
        XCTAssertFalse(detail.app.buttons["Dismiss"].exists, "the no-cache banner offers Dismiss")
    }

    // MARK: Buy

    @MainActor
    // LST1-8: the old version looked for the system navigation bar "Record Purchase" and a "Cancel" bar button of the
    // old form. Buy now opens the quick sheet (buy.sheet, buy.cancel); the rest of the test is unchanged.
    func testBuyOpensRecordPurchaseForThatItem() throws {
        let (_, detail) = openList(child)
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 15))
        XCTAssertTrue(detail.buy(id: openItem).exists, "an available item has no Buy button")
        XCTAssertTrue(detail.buy(id: partialItem).exists, "a partly bought item has no Buy button")
        XCTAssertFalse(detail.buy(id: boughtItem).exists, "a bought item has a Buy button")
        XCTAssertFalse(detail.buy(id: surpriseItem).exists, "a wrapped item has a Buy button")

        detail.buy(id: openItem).tap()
        let cost = detail.app.textFields[UITestIdentifiers.Buy.cost]
        XCTAssertTrue(cost.waitForExistence(timeout: 15), "Buy did not open the record purchase sheet")
        XCTAssertTrue(
            detail.app.staticTexts["Building Blocks"].waitForExistence(timeout: 10),
            "the record purchase sheet is not for the tapped item"
        )
        detail.app.buttons[UITestIdentifiers.Buy.cancel].tap()
        XCTAssertTrue(detail.waitUntilGone(cost), "Cancel did not close the sheet")
        XCTAssertTrue(detail.root.exists, "the list detail is not shown after cancelling")
    }

    // MARK: Item view setting

    @MainActor
    func testItemView_persistsAcrossRelaunchAndIsSeparateFromTheDashboard() throws {
        let (home, detail) = openList(child)
        XCTAssertTrue(detail.itemViewDetailed.waitForExistence(timeout: 15), "the item view switch is missing")
        XCTAssertTrue(detail.itemViewDetailed.isSelected, "Detailed is not the default item view")
        let detailedHeight = detail.row(id: openItem).frame.height

        detail.itemViewCompact.tap()
        let selected = NSPredicate(format: "isSelected == true")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: selected, object: detail.itemViewCompact)], timeout: 10),
            .completed, "Compact is not selected after tapping it"
        )
        XCTAssertLessThan(detail.row(id: openItem).frame.height, detailedHeight, "the Compact row is not smaller")
        home.app.terminate()

        // Relaunch WITHOUT -uiTestResetState: the choice is remembered on the device.
        let kept = signInAndWait(app: UITestLaunch.relaunchKeepingState(fixture: "standard", now: Self.pinnedNow))
        XCTAssertTrue(kept.viewSwitchDetailed.isSelected, "the item view setting changed the Dashboard's own view")
        let reopened = openList(child, from: kept)
        XCTAssertTrue(reopened.itemViewCompact.waitForExistence(timeout: 15))
        XCTAssertTrue(reopened.itemViewCompact.isSelected, "the item view was not remembered after a relaunch")
    }

    // MARK: Stale banner

    @MainActor
    func testStaleBanner_failedRefreshShowsItAndRetryClearsIt() throws {
        let (_, detail) = openList(child, fixture: "dashStale")
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 15), "the first load did not show the items")
        XCTAssertFalse(detail.bannerStale.exists, "the stale banner shows before any refresh failed")

        detail.pullToRefresh()
        XCTAssertTrue(detail.bannerStale.waitForExistence(timeout: 20), "the stale banner did not appear after a failed refresh")
        XCTAssertTrue(
            detail.bannerStale.label.contains("Couldn't update. Showing saved data."), "banner: \(detail.bannerStale.label)"
        )
        XCTAssertTrue(detail.bannerRetry.exists, "list.banner.retry is missing")
        XCTAssertEqual(detail.bannerRetry.label, "Retry")
        XCTAssertTrue(detail.row(id: openItem).exists, "the saved data disappeared with the banner")

        detail.bannerRetry.tap()
        XCTAssertTrue(detail.waitUntilGone(detail.bannerStale, timeout: 20), "the stale banner is still shown after Retry")
        XCTAssertTrue(detail.row(id: openItem).exists)
    }

    /// POLISH8-1 (H1): the restyled banner button still takes the tap: Dismiss clears the stale banner and the saved
    /// data stays.
    @MainActor
    func testStaleBanner_dismissClearsIt() throws {
        let (_, detail) = openList(child, fixture: "dashStale")
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 15), "the first load did not show the items")

        detail.pullToRefresh()
        XCTAssertTrue(detail.bannerStale.waitForExistence(timeout: 20), "the stale banner did not appear after a failed refresh")
        let dismiss = detail.app.buttons["Dismiss"].firstMatch
        XCTAssertTrue(dismiss.exists, "the stale banner has no Dismiss")

        dismiss.tap()
        XCTAssertTrue(detail.waitUntilGone(detail.bannerStale, timeout: 20), "the stale banner is still shown after Dismiss")
        XCTAssertTrue(detail.row(id: openItem).exists, "the saved data disappeared with the banner")
    }

    // MARK: Recipient (blind)

    @MainActor
    func testRecipient_noBuyNoCellsNoStateWords() throws {
        let (_, detail) = openList(own)
        XCTAssertTrue(detail.row(id: "mock-item-self-1").waitForExistence(timeout: 15), "the item rows did not appear")
        XCTAssertTrue(detail.row(id: "mock-item-self-2").exists)
        XCTAssertEqual(detail.buyButtons.count, 0, "a recipient has a Buy button")
        XCTAssertEqual(detail.statCells.count, 0, "a recipient has stat cells")
        XCTAssertFalse(detail.row(id: "mock-item-self-3").exists, "the off-list item is shown to the recipient")
        XCTAssertTrue(detail.addButton.exists, "a recipient with canCreateItem has no plus")

        let banned = ["bought", "purchased", "wrapped", "gifted", "surprise", "available"]
        let rows = detail.rows
        XCTAssertGreaterThan(rows.count, 0, "the rows were not found, so the check would be vacuous")
        for index in 0..<rows.count {
            let label = rows.element(boundBy: index).label.lowercased()
            for word in banned {
                XCTAssertFalse(label.contains(word), "row label \"\(label)\" contains \(word)")
            }
        }
        let sentence = detail.sentence.label.lowercased()
        for word in banned {
            XCTAssertFalse(sentence.contains(word), "sentence \"\(sentence)\" contains \(word)")
        }
        XCTAssertEqual(detail.retiredElements.count, 0, "an identifier of the old screen is shown")
    }
}
