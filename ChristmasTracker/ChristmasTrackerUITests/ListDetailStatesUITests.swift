//
//  ListDetailStatesUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9 (mock lane, runs in Full; run it per class with `--only ListDetailStatesUITests`): the state scenarios of
//  spec 02 section 11 on the REAL screen, read by words and identifiers, not pixels. LST-1 (group order, rule 10),
//  LST-2 near limit, LST-3 over (wired), LST-4 done, LST-5 co-owner meta, LST-6 member plus, LST-8 viewer, LST-9
//  archived, LST-10 and LST-11 empty, LST-12 every state, LST-14 loading, LST-22 priority and LST-24 older year.
//  Fixtures: `standard`, `budgetNearLimit`, `dashOver`, `allListScenarios`, `dashArchivedOnly`, `dashSlowLoad`,
//  `listScenarios` and `listOlderYear` (see `ui-test-conventions.md`).
//

import XCTest

final class ListDetailStatesUITests: ListDetailUITestCase {

    private let child = "mock-list-child"

    // MARK: LST-1 shopper

    @MainActor
    func testLST1_shopper_groupsInOrderAndTheRule10SentenceNamesTheTopOpenItem() throws {
        let (_, detail) = openList(child)
        XCTAssertTrue(detail.row(id: "mock-item-child-3").waitForExistence(timeout: 15), "the item rows did not appear")
        let open = detail.group("open")
        let bought = detail.group("bought")
        let surprises = detail.group("surprises")
        for (name, group) in [("open", open), ("bought", bought), ("surprises", surprises)] {
            XCTAssertTrue(group.exists, "list.group.\(name) is missing")
        }
        XCTAssertLessThan(open.frame.minY, bought.frame.minY, "STILL TO BUY is not above BOUGHT")
        XCTAssertLessThan(bought.frame.minY, surprises.frame.minY, "BOUGHT is not above SURPRISES")
        let sentence = plain(detail.sentence.label)
        XCTAssertTrue(sentence.contains("2 items still open"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Highest priority: Picture Book"), "sentence: \(sentence)")
        XCTAssertEqual(detail.statCells.count, 3, "a shopper has three stat cells")
    }

    // MARK: LST-2 near limit, LST-3 over

    @MainActor
    func testLST2_nearLimit_sentenceChipAndSpentCellWarn() throws {
        let (_, detail) = openList(child, fixture: "budgetNearLimit")
        XCTAssertTrue(detail.sentence.waitForExistence(timeout: 15), "list.sentence is missing")
        let sentence = plain(detail.sentence.label)
        XCTAssertTrue(sentence.contains("You've used 93% of Tommy D.'s budget"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Near limit"), "no Near limit chip words: \(sentence)")
        XCTAssertTrue(sentence.contains("$40.00 left"), "sentence: \(sentence)")
        XCTAssertTrue(detail.statSpent.waitForExistence(timeout: 15), "list.stat.spent is missing")
        XCTAssertEqual(plain(detail.statSpent.label), "Spent, $560.00 of $600.00")
        XCTAssertFalse(sentence.contains("Over budget"), "a near-limit list reads as over budget")
    }

    @MainActor
    func testLST3_over_sentenceChipAndOverByCellOnTheWiredScreen() throws {
        let (_, detail) = openList("mock-list-member", fixture: "dashOver")
        XCTAssertTrue(detail.sentence.waitForExistence(timeout: 15), "list.sentence is missing")
        let sentence = plain(detail.sentence.label)
        XCTAssertTrue(sentence.contains("over budget for Jordan Sample"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Over budget"), "no Over budget chip words: \(sentence)")
        XCTAssertTrue(detail.statSpent.waitForExistence(timeout: 15), "list.stat.spent is missing")
        XCTAssertEqual(plain(detail.statSpent.label), "Over by, $30.00, limit $300.00")
    }

    // MARK: LST-4 done

    @MainActor
    func testLST4_done_allBoughtChipNoOpenGroupNoBuy() throws {
        let (_, detail) = openList("mock-list-allbought", fixture: "listScenarios")
        XCTAssertTrue(detail.row(id: "mock-item-done-1").waitForExistence(timeout: 15), "the item rows did not appear")
        let sentence = plain(detail.sentence.label)
        XCTAssertTrue(sentence.contains("All bought"), "no All bought chip words: \(sentence)")
        XCTAssertTrue(sentence.contains("Everything's bought"), "sentence: \(sentence)")
        XCTAssertFalse(detail.group("open").exists, "a list with nothing left has a STILL TO BUY group")
        XCTAssertTrue(detail.group("bought").exists, "list.group.bought is missing")
        XCTAssertEqual(detail.buyButtons.count, 0, "a finished list has Buy buttons")
    }

    // MARK: LST-5 co-owner, LST-6 member, LST-8 viewer

    @MainActor
    func testLST5_coOwner_metaLineSaysOwnedByTheOwner() throws {
        let (_, detail) = openList("mock-list-roster-co", fixture: "listScenarios")
        XCTAssertTrue(detail.meta.waitForExistence(timeout: 15), "list.meta is missing")
        XCTAssertEqual(plain(detail.meta.label), "For Quinn Sample · 2031 · Owned by Pat Sample")
        XCTAssertEqual(detail.title.label, "Quinn's Co-Owned List")
    }

    @MainActor
    func testLST6_member_plusSaysAddASurpriseGift() throws {
        let (_, detail) = openList("mock-list-member")
        XCTAssertTrue(detail.addButton.waitForExistence(timeout: 15), "list.add is missing for a member")
        XCTAssertEqual(detail.addButton.label, "Add a surprise gift")
    }

    @MainActor
    func testLST8_viewer_followingSentenceFlatItemsNoPlus() throws {
        let (_, detail) = openList("mock-list-viewer", fixture: "allListScenarios")
        XCTAssertTrue(detail.sentence.waitForExistence(timeout: 15), "list.sentence is missing")
        let sentence = plain(detail.sentence.label)
        XCTAssertTrue(sentence.contains("You're following this list"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Take a look at what's on it."), "sentence: \(sentence)")
        XCTAssertTrue(detail.row(id: "mock-item-viewer-1").waitForExistence(timeout: 15), "the item rows did not appear")
        XCTAssertTrue(detail.group("items").exists, "list.group.items is missing")
        XCTAssertFalse(detail.addButton.exists, "a viewer has a plus")
        XCTAssertEqual(detail.statCells.count, 0, "a viewer has stat cells")
        XCTAssertEqual(detail.buyButtons.count, 0, "a viewer has Buy buttons")
    }

    // MARK: LST-9 archived

    @MainActor
    func testLST9_archived_chipNoPlusNoBuyNoLimitStateNoRestore() throws {
        let home = launchDashboard(fixture: "dashArchivedOnly")
        XCTAssertTrue(home.reveal(home.archived), "dashboard.archived is missing")
        home.archived.tap()
        let screen = ArchivedListsScreen(app: home.app)
        XCTAssertTrue(screen.waitUntilVisible(), "the archived lists screen did not open")
        let row = screen.row(id: "mock-list-archived")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the archived row is missing")
        let detail = openListDetail(tapping: row, app: home.app)
        XCTAssertTrue(detail.sentence.waitForExistence(timeout: 15), "list.sentence is missing")
        XCTAssertTrue(detail.row(id: "mock-item-archived-1").waitForExistence(timeout: 15), "the item rows did not appear")

        let sentence = plain(detail.sentence.label)
        XCTAssertTrue(sentence.contains("Archived"), "no Archived chip words: \(sentence)")
        XCTAssertFalse(sentence.contains("Over budget") || sentence.contains("Near limit"), "limit state: \(sentence)")
        XCTAssertFalse(detail.addButton.exists, "an archived list has a plus")
        XCTAssertEqual(detail.buyButtons.count, 0, "an archived list has Buy buttons")
        if detail.statSpent.exists {
            let spent = plain(detail.statSpent.label)
            XCTAssertFalse(spent.contains("Over by") || spent.contains(" of $"), "the spend cell shows a limit: \(spent)")
        }

        openActions(detail)
        XCTAssertFalse(detail.app.buttons[UITestIdentifiers.ListBody.menuArchive].exists, "Archive list on an archived list")
        let restore = detail.app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "restore"))
        XCTAssertEqual(restore.count, 0, "the menu offers a Restore")
    }

    // MARK: LST-10, LST-11 empty

    @MainActor
    func testLST10_emptyCanAdd_cardAndAddTheFirstItem() throws {
        let (_, detail) = openList("mock-list-empty", fixture: "listScenarios")
        XCTAssertTrue(detail.emptyCard.waitForExistence(timeout: 15), "list.empty is missing")
        let sentence = plain(detail.sentence.label)
        XCTAssertTrue(sentence.contains("No items yet"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Add the first item to get started."), "sentence: \(sentence)")
        XCTAssertTrue(detail.emptyAdd.exists, "list.empty.add is missing for a user who can add")
        XCTAssertEqual(detail.emptyAdd.label, "Add the first item")
        XCTAssertEqual(detail.statCells.count, 0, "an empty list has stat cells")
        XCTAssertEqual(detail.groups.count, 0, "an empty list has item groups")

        detail.emptyAdd.tap()
        let nameField = detail.app.descendants(matching: .any)[UITestIdentifiers.ItemAdd.nameField]
        XCTAssertTrue(nameField.waitForExistence(timeout: 15), "the add button did not open Add item")
    }

    @MainActor
    func testLST11_emptyRecipient_startYourListSentenceAndCard() throws {
        let (_, detail) = openList("mock-list-empty-self", fixture: "listScenarios")
        XCTAssertTrue(detail.emptyCard.waitForExistence(timeout: 15), "list.empty is missing")
        let sentence = plain(detail.sentence.label)
        XCTAssertTrue(sentence.contains("Start your list"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Add things you'd like to receive."), "sentence: \(sentence)")
        XCTAssertTrue(detail.emptyAdd.exists, "a recipient who can create items has no add button in the empty card")
        XCTAssertEqual(detail.statCells.count, 0, "an empty recipient list has stat cells")
        XCTAssertEqual(detail.buyButtons.count, 0, "an empty recipient list has Buy buttons")
    }

    // MARK: LST-12 every state

    @MainActor
    func testLST12_everyStateHasItsWordsAndTheBuyButtonsFollowThem() throws {
        let (_, detail) = openList("mock-list-states", fixture: "listScenarios")
        XCTAssertTrue(detail.row(id: "mock-item-states-1").waitForExistence(timeout: 15), "the item rows did not appear")
        let expected: [(id: String, words: [String])] = [
            ("mock-item-states-1", ["Plain Open Item", "High priority", "Available"]),
            ("mock-item-states-2", ["Partly Bought Item", "High priority", "1 of 3 bought"]),
            ("mock-item-states-3", ["Mine Bought Item", "Medium priority", "Bought by you"]),
            ("mock-item-states-4", ["Theirs Bought Item", "Medium priority", "Already bought"]),
            ("mock-item-states-5", ["Wrapped Item", "Medium priority", "Wrapped"]),
            ("mock-item-states-6", ["Gifted Item", "Low priority", "Gifted"])
        ]
        for (id, words) in expected {
            let row = detail.row(id: id)
            XCTAssertTrue(row.exists, "\(id) is missing")
            let label = plain(row.label)
            for word in words {
                XCTAssertTrue(label.contains(word), "\(id): \"\(label)\" lacks \"\(word)\"")
            }
        }
        // Buy only on the open and the partly bought item.
        XCTAssertEqual(detail.buyButtons.count, 2, "Buy buttons: open and partly bought only")
        XCTAssertTrue(detail.buy(id: "mock-item-states-1").exists && detail.buy(id: "mock-item-states-2").exists)
        XCTAssertTrue(detail.group("open").exists && detail.group("bought").exists)
        XCTAssertFalse(detail.group("surprises").exists, "the states list has no surprise")
        XCTAssertEqual(detail.statCells.count, 3)
    }

    // MARK: LST-14 loading

    @MainActor
    func testLST14_loading_skeletonWithABusyLabelThenContent() throws {
        let home = launchDashboard(fixture: "dashSlowLoad")
        scrollIntoView(child, on: home).tap()
        let detail = ListDetailScreen(app: home.app)
        // The list repository holds the detail request for `MockFixture.slowLoadDelay` seconds.
        XCTAssertTrue(detail.loading.waitForExistence(timeout: 10), "the loading skeleton did not show")
        XCTAssertEqual(detail.loading.label, "Loading list")
        XCTAssertFalse(detail.root.exists, "the content shows while the skeleton does")
        XCTAssertEqual(detail.statCells.count, 0, "the skeleton shows stat cells (POLISH1 B10)")
        XCTAssertTrue(detail.row(id: "mock-item-child-3").waitForExistence(timeout: 30), "the content did not follow the skeleton")
        XCTAssertTrue(detail.waitUntilGone(detail.loading), "the skeleton is still shown with the content")
    }

    // MARK: LST-22 priority

    @MainActor
    func testLST22_priority_wordsAndOrderHighFirstThenByName() throws {
        let (_, detail) = openList("mock-list-priority", fixture: "listScenarios")
        XCTAssertTrue(detail.row(id: "mock-item-prio-1").waitForExistence(timeout: 15), "the item rows did not appear")
        let expected: [(id: String, label: String)] = [
            ("mock-item-prio-1", "Green Scarf. High priority."),
            ("mock-item-prio-3", "Amber Mug. Medium priority."),
            ("mock-item-prio-2", "Blue Mug. Medium priority."),
            ("mock-item-prio-4", "Red Hat. Low priority.")
        ]
        for (id, start) in expected {
            XCTAssertTrue(plain(detail.row(id: id).label).hasPrefix(start), "\(id): \(detail.row(id: id).label)")
        }
        XCTAssertEqual(
            detail.rowIdentifiersTopDown,
            expected.map { UITestIdentifiers.ListBody.item(id: $0.id) },
            "the rows are not High first, then by name"
        )
    }

    // MARK: LST-24 older year

    @MainActor
    func testLST24_olderYear_noLimitStateAndTheSpendWithoutALimit() throws {
        let (_, detail) = openList("mock-list-child-older", fixture: "listOlderYear")
        XCTAssertTrue(detail.row(id: "mock-item-older-1").waitForExistence(timeout: 15), "the item rows did not appear")
        let sentence = plain(detail.sentence.label)
        XCTAssertTrue(sentence.contains("1 item still open"), "sentence: \(sentence)")
        XCTAssertFalse(sentence.contains("Over budget") || sentence.contains("Near limit"), "limit state: \(sentence)")
        XCTAssertTrue(detail.statSpent.waitForExistence(timeout: 15), "list.stat.spent is missing")
        // Tommy's limit that year is $200 and the spend $300: the older year shows the amount alone.
        XCTAssertTrue(
            wait(detail.statSpent, until: "label CONTAINS %@", "$300.00"), "spent cell: \(detail.statSpent.label)"
        )
        XCTAssertEqual(plain(detail.statSpent.label), "Spent, $300.00 on this list")
        XCTAssertEqual(detail.meta.label.contains("2030"), true, "meta: \(detail.meta.label)")
    }
}
