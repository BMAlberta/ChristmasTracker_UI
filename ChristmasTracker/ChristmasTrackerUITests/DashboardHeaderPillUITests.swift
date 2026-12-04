//
//  DashboardHeaderPillUITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: the tests of DSH-5, DSH-18 and DSH-9 (pill dates and the empty state) moved out of DashboardHeaderUITests so parallel workers can share the work.
//  Test names and bodies are unchanged; the shared helpers are in DashboardUITestCase.
//

import XCTest

final class DashboardHeaderPillUITests: DashboardUITestCase {

    // MARK: DSH-5 week, DSH-18 pill dates

    @MainActor
    func testDSH5_week_pillIsGoldWithinSevenDays() throws {
        let home = launchDashboard(fixture: "standard", now: "2031-12-20")
        XCTAssertTrue(home.pill.exists, "no pill on 20 December")
        XCTAssertEqual(home.pill.label, "5 days to Christmas")
        XCTAssertTrue(home.isPillSoon, "the pill is not the emphasized one (dashboard.pillSoon) within 7 days")
        XCTAssertFalse(home.pillNormal.exists, "the normal pill (dashboard.pill) is shown together with the emphasized one")
    }

    @MainActor
    func testDSH18_pillDates_earlyOctoberShowsTheCountWithoutEmphasis() throws {
        let days = Self.daysToChristmas(year: Self.pinnedYear, month: 10, day: 1)
        XCTAssertGreaterThan(days, 7)
        let home = launchDashboard(fixture: "standard", now: "\(Self.pinnedYear)-10-01")
        XCTAssertTrue(home.pill.exists, "no pill on 1 October")
        XCTAssertEqual(home.pill.label, "\(days) days to Christmas")
        XCTAssertFalse(home.isPillSoon, "the pill is emphasized more than 7 days before Christmas")
        XCTAssertTrue(home.pillNormal.exists, "the normal pill uses the identifier dashboard.pill")
    }

    @MainActor
    func testDSH18_pillDates_noPillOn30September() throws {
        let home = launchDashboard(fixture: "standard", now: "\(Self.pinnedYear)-09-30")
        XCTAssertFalse(home.pill.exists, "a pill is shown on 30 September")
        XCTAssertFalse(home.isPillSoon)
    }

    @MainActor
    func testDSH18_pillDates_christmasDayShowsMerryChristmas() throws {
        let home = launchDashboard(fixture: "standard", now: "\(Self.pinnedYear)-12-25")
        XCTAssertTrue(home.pill.exists, "no pill on 25 December")
        XCTAssertEqual(home.pill.label, "Merry Christmas")
        XCTAssertTrue(home.isPillSoon, "the Christmas Day pill is not the emphasized one (dashboard.pillSoon)")
    }

    @MainActor
    func testDSH18_pillDates_noPillOn26December() throws {
        let home = launchDashboard(fixture: "standard", now: "\(Self.pinnedYear)-12-26")
        XCTAssertFalse(home.pill.exists, "a pill is shown on 26 December")
    }

    // MARK: DSH-9 empty (mock)

    @MainActor
    func testDSH9_empty_rule1AndCreateAListOpensTheForm() throws {
        let home = launchDashboard(fixture: "emptyLists")
        XCTAssertTrue(home.sentence.label.contains("Let's start your first list"), "sentence: \(home.sentence.label)")
        XCTAssertTrue(home.statBought.label.contains("0"), "BOUGHT: \(home.statBought.label)")
        XCTAssertTrue(home.statSpent.label.contains("$0.00"), "SPENT: \(home.statSpent.label)")
        XCTAssertTrue(home.statBudget.label.contains("None"), "BUDGET: \(home.statBudget.label)")
        XCTAssertEqual(home.entries.count, 0, "an empty dashboard shows list entries")

        XCTAssertTrue(home.emptyCreate.exists, "the Create a list button is missing")
        home.emptyCreate.tap()
        XCTAssertTrue(CreateListScreen(app: home.app).waitUntilVisible(), "The Create list form did not open")
    }
}
