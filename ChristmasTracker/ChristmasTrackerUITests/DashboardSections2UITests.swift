//
//  DashboardSections2UITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: the tests of DSH-15 to DSH-21 (open, viewer only, co-owner, archived only, older year, accessibility value) moved out of DashboardSectionsUITests so parallel workers can share the work.
//  Test names and bodies are unchanged; the shared helpers are in DashboardUITestCase.
//

import XCTest

final class DashboardSections2UITests: DashboardUITestCase {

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
