//
//  DashboardSectionsUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3 (mock lane, red until S4/S5): sections, entries, tags and the accessibility contract of
//  the redesigned dashboard. One test per scenario ID (spec 01 section 8), clock pinned.
//
//  Contract used (spec 01 sections 4, 5.4, 7, 10):
//  - A section marker (`dashboard.section*`) sits above its entries (smaller frame top edge).
//  - An entry is ONE element `dashboard.card.<id>` or `dashboard.row.<id>`; label "NAME. TITLE.",
//    value with the numbers for lists you can buy on; own and following entries have NO value.
//  - Section order is shopping, done, own, following, then `dashboard.archived`. Sections are built
//    eagerly (all exist in the tree); `reveal` scrolls for a lazy build.
//  - allListScenarios has no list that is fully bought, so DSH-7 shows three sections plus the
//    archived link (the spec text says "four"; the done section needs an all-bought list).
//

import XCTest

final class DashboardSectionsUITests: DashboardUITestCase {

    // MARK: DSH-6 done

    @MainActor
    func testDSH6_done_everythingBoughtListsUnderNothingLeftToBuy() throws {
        let home = launchDashboard(fixture: "dashAllBought")
        XCTAssertTrue(home.sectionDone.exists, "dashboard.sectionDone is missing")
        XCTAssertFalse(home.sectionShopping.exists, "dashboard.sectionShopping is shown but nothing is left to buy")
        let child = home.entry(id: "mock-list-child")
        let member = home.entry(id: "mock-list-member")
        XCTAssertTrue(child.exists && member.exists, "a done entry is missing")
        XCTAssertGreaterThan(child.frame.minY, home.sectionDone.frame.minY)
        XCTAssertGreaterThan(member.frame.minY, home.sectionDone.frame.minY)
        // "No '$' in the value of a done entry" is the test-writer's reading of 'quiet entry' (spec 4: "All
        // bought" with a check, no spend figures). The spec does not say whether a done entry has a value at all.
        XCTAssertFalse(DashboardHomeScreen.value(of: child).contains("$"), "a done entry shows spend figures")
        XCTAssertTrue(DashboardHomeScreen.areOrderedTopDown([home.sectionDone, home.sectionOwn]))
    }

    // MARK: DSH-7 mixed

    @MainActor
    func testDSH7_mixed_sectionsInOrderViewerShowsNoValueArchivedLinkWithCount() throws {
        let home = launchDashboard(fixture: "allListScenarios")
        let sections = [home.sectionShopping, home.sectionOwn, home.sectionFollowing, home.archived]
        // Contract: sections and the archived link are built eagerly, so they are in the accessibility
        // tree without scrolling (no `reveal`). A lazy build would make this fail on purpose.
        for element in sections {
            XCTAssertTrue(element.exists, "a section or the archived link is not in the tree without scrolling (eager build)")
        }
        XCTAssertFalse(home.sectionDone.exists, "no list is fully bought, so no done section")
        XCTAssertTrue(DashboardHomeScreen.areOrderedTopDown(sections), "sections are not in the order shopping, own, following, archived")

        let child = home.entry(id: "mock-list-child")
        let member = home.entry(id: "mock-list-member")
        let own = home.entry(id: "mock-list-self")
        let viewer = home.entry(id: "mock-list-viewer")
        // Entries may be built lazily inside their section: scroll to them (the sections above are eager).
        for entry in [child, member, own, viewer] { XCTAssertTrue(home.reveal(entry), "an entry is missing") }
        XCTAssertTrue(DashboardHomeScreen.areOrderedTopDown([home.sectionShopping, child]))
        XCTAssertTrue(DashboardHomeScreen.areOrderedTopDown([home.sectionShopping, member, home.sectionOwn, own]))
        XCTAssertTrue(DashboardHomeScreen.areOrderedTopDown([home.sectionOwn, own, home.sectionFollowing, viewer, home.archived]))

        XCTAssertEqual(DashboardHomeScreen.value(of: viewer), "", "the viewer entry shows a value")
        XCTAssertTrue(home.archived.label.contains("Archived lists"), "archived link: \(home.archived.label)")
        XCTAssertTrue(home.archived.label.contains("(1)"), "archived link has no count: \(home.archived.label)")
        XCTAssertFalse(home.entry(id: "mock-list-archived").exists, "an archived list is shown in a section")
    }

    // MARK: DSH-8 solo (mock)

    @MainActor
    func testDSH8_solo_ownListNotSharedShowsRule2() throws {
        let home = launchDashboard(fixture: "dashSolo")
        XCTAssertTrue(home.sentence.label.contains("Invite family to your list"), "sentence: \(home.sentence.label)")
        XCTAssertTrue(home.sectionOwn.exists)
        XCTAssertFalse(home.sectionShopping.exists)
        XCTAssertEqual(home.tags.matching(NSPredicate(format: "label == %@", "Not shared yet")).count, 1)
    }

    @MainActor
    func testDSH8_solo_ownListSharedShowsRule3() throws {
        let home = launchDashboard(fixture: "dashSoloShared")
        XCTAssertTrue(home.sentence.label.contains("Your list is ready"), "sentence: \(home.sentence.label)")
        XCTAssertEqual(home.tags.matching(NSPredicate(format: "label == %@", "Shared with 3")).count, 1)
    }

    // MARK: DSH-13 privacy

    @MainActor
    func testDSH13_privacy_ownAndFollowingEntriesCarryNoCountsProgressOrSpend() throws {
        let home = launchDashboard(fixture: "allListScenarios")
        let ids = ["mock-list-self", "mock-list-viewer", "mock-list-public", "mock-list-coowner"]
        for id in ids {
            let entry = home.entry(id: id)
            XCTAssertTrue(home.reveal(entry), "the entry \(id) is missing")
            XCTAssertEqual(DashboardHomeScreen.value(of: entry), "", "\(id) has an accessibility value")
            XCTAssertFalse(DashboardHomeScreen.hasDigitOrCurrency(entry.label), "\(id) label has digits or currency: \(entry.label)")
            // Nothing bar-like at all inside the card: no progress indicator, no progress/bar identifier,
            // no element labelled as a bar (see DashboardHomeScreen.barLikeDescendants).
            XCTAssertEqual(DashboardHomeScreen.barLikeDescendants(of: entry).count, 0, "\(id) contains a bar-like element")
            // Contract: the label is "NAME. TITLE." and the tag is a separate element, so no tag words in it.
            XCTAssertNotNil(entry.label.range(of: #"^.+\. .+\.$"#, options: .regularExpression), "\(id) label is not 'NAME. TITLE.': \(entry.label)")
            let tag = home.tag(id: id)
            if tag.exists {
                XCTAssertFalse(entry.label.contains(tag.label), "\(id) label carries the tag text: \(entry.label)")
            }
        }
        // The check is not vacuous: a list you can buy on does carry a value.
        let shopping = home.entry(id: "mock-list-child")
        XCTAssertNotEqual(DashboardHomeScreen.value(of: shopping), "", "the shopping card has no value")
        XCTAssertEqual(DashboardHomeScreen.barLikeDescendants(of: shopping).count, 0, "the shopping card exposes its bar")
        XCTAssertEqual(home.app.progressIndicators.count, 0, "a progress bar is in the accessibility tree")
    }

    // MARK: DSH-15 open

    @MainActor
    func testDSH15_open_tappingACardOpensListDetail() throws {
        let home = launchDashboard(fixture: "standard")
        let card = home.card(id: "mock-list-child")
        XCTAssertTrue(card.exists)
        card.tap()
        XCTAssertTrue(ListDetailScreen(app: home.app).waitUntilVisible(), "List detail did not open")
    }

    // MARK: DSH-16 viewer only, DSH-19 co-owner

    @MainActor
    func testDSH16_viewerOnly_rule3bAndOnlyTheFollowingSection() throws {
        let home = launchDashboard(fixture: "dashViewerOnly")
        XCTAssertTrue(home.sentence.label.contains("Nothing to shop for yet"), "sentence: \(home.sentence.label)")
        XCTAssertTrue(home.sentence.label.contains("Lists you follow are below."))
        XCTAssertTrue(home.sectionFollowing.exists)
        XCTAssertFalse(home.sectionShopping.exists)
        XCTAssertFalse(home.sectionDone.exists)
        XCTAssertFalse(home.sectionOwn.exists)
        XCTAssertEqual(home.entries.count, 2)
    }

    @MainActor
    func testDSH19_coOwner_tagsCoOwnerAndViewerWithNoCountsOrSpend() throws {
        let home = launchDashboard(fixture: "dashViewerOnly")
        let coOwnerTags = home.tags.matching(NSPredicate(format: "label == %@", "Co-owner"))
        let viewerTags = home.tags.matching(NSPredicate(format: "label == %@", "Viewer"))
        XCTAssertEqual(coOwnerTags.count, 1, "expected one Co-owner tag")
        XCTAssertEqual(viewerTags.count, 1, "expected one Viewer tag")
        for index in 0..<home.entries.count {
            let entry = home.entries.element(boundBy: index)
            XCTAssertEqual(DashboardHomeScreen.value(of: entry), "", "a following entry has a value")
            XCTAssertFalse(DashboardHomeScreen.hasDigitOrCurrency(entry.label), "label: \(entry.label)")
            XCTAssertEqual(DashboardHomeScreen.barLikeDescendants(of: entry).count, 0, "a following entry has a bar-like element")
            XCTAssertFalse(entry.label.contains("Co-owner") || entry.label.contains("Viewer"), "the label carries the tag text: \(entry.label)")
        }
    }

    // MARK: DSH-17 archived only

    @MainActor
    func testDSH17_archivedOnly_rule3cArchivedLinkAndNoSections() throws {
        let home = launchDashboard(fixture: "dashArchivedOnly")
        XCTAssertTrue(home.sentence.label.contains("Nothing active right now"), "sentence: \(home.sentence.label)")
        XCTAssertTrue(home.sentence.label.contains("Start a new list any time."))
        XCTAssertTrue(home.reveal(home.archived), "dashboard.archived is missing")
        XCTAssertTrue(home.archived.label.contains("(2)"), "archived link: \(home.archived.label)")
        for section in [home.sectionShopping, home.sectionDone, home.sectionOwn, home.sectionFollowing] {
            XCTAssertFalse(section.exists, "a section is shown with only archived lists")
        }
        XCTAssertEqual(home.entries.count, 0)
    }

    // MARK: DSH-20 older year

    @MainActor
    func testDSH20_olderYear_aListFromAnEarlierYearShowsNoTagEdgeOrSpend() throws {
        let home = launchDashboard(fixture: "dashOlderYear")
        // Jordan is over his limit this year: exactly one Over by tag, on the current-year list.
        let overTags = home.tags.matching(NSPredicate(format: "label BEGINSWITH %@", "Over by"))
        XCTAssertEqual(overTags.count, 1, "the Over by tag must appear on the current-year list only")
        XCTAssertTrue(home.tag(id: "mock-list-member").label.hasPrefix("Over by"))

        // Spend appears in the value of the current-year lists you can buy on (Tommy's and Jordan's), not
        // in the older list's.
        let withSpend = home.entries.matching(NSPredicate(format: "value CONTAINS[c] %@", "spent"))
        XCTAssertEqual(withSpend.count, 2, "only the two current-year lists may show spend")
    }

    // MARK: DSH-21 accessibility value

    @MainActor
    func testDSH21_accessibilityValue_cardLabelIsNameAndTitleAndValueReadsTheCounts() throws {
        let home = launchDashboard(fixture: "standard")
        let card = home.card(id: "mock-list-member")
        XCTAssertTrue(card.exists)
        XCTAssertEqual(card.label, "Jordan Sample. Pat's Holiday List.")
        let value = DashboardHomeScreen.value(of: card)
        XCTAssertTrue(value.contains("2 of 5 bought"), "value: \(value)")
        XCTAssertTrue(value.contains("$79.99") && value.contains("$300.00"), "value: \(value)")
        XCTAssertEqual(DashboardHomeScreen.barLikeDescendants(of: card).count, 0, "the bar is in the accessibility tree")

        let child = home.card(id: "mock-list-child")
        XCTAssertTrue(child.label.hasPrefix("Tommy D."))
        XCTAssertTrue(child.label.contains("Tommy's Wishes"))
        XCTAssertTrue(DashboardHomeScreen.value(of: child).contains("8 of 12 bought"))
    }
}
