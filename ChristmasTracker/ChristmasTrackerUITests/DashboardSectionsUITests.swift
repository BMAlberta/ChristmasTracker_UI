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
//  ui-test-speed-b S1: the later tests moved to DashboardSections2UITests (parallel workers distribute per class).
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
}
