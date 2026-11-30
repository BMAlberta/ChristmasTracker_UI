//
//  DashboardHeaderUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3 (mock lane, red until S4/S5): the header of the redesigned dashboard: state sentence, stat
//  cells, tone, countdown pill and the empty state. One test per scenario ID (spec 01 section 8).
//  Every launch pins the clock (`-uiTestNow`), so years never come from the real date.
//
//  Contract used (spec 01 sections 3, 7, 10):
//  - `dashboard.sentence` is one element; its label holds the headline, the supporting line and the
//    chip words ("Near limit", "Over budget").
//  - `dashboard.stat*` are one element each; their label holds the label words, the value and the sub line.
//  - The pill: label is the full phrase. The normal pill has identifier `dashboard.pill`; the emphasized
//    (gold) pill, at 7 days or fewer and on Christmas Day, has identifier `dashboard.pillSoon`. There is no
//    accessibility value convention. `home.pill` finds either; `home.isPillSoon` tells them apart.
//

import XCTest

final class DashboardHeaderUITests: DashboardUITestCase {

    // MARK: DSH-1 typical

    @MainActor
    func testDSH1_typical_standardShowsRule7ThreeCellsAndTheShoppingCards() throws {
        let home = launchDashboard(fixture: "standard")

        XCTAssertTrue(home.header.exists, "dashboard.header is missing")
        XCTAssertTrue(home.sentence.label.contains("$744.51 left in your budget"), "sentence: \(home.sentence.label)")
        XCTAssertTrue(home.sentence.label.contains("You've spent $255.49 of $1,000.00."), "sentence: \(home.sentence.label)")

        XCTAssertTrue(home.statBought.exists && home.statSpent.exists && home.statBudget.exists, "a stat cell is missing")
        XCTAssertTrue(home.statBought.label.contains("4"), "BOUGHT: \(home.statBought.label)")
        XCTAssertTrue(home.statSpent.label.contains("$255.49"), "SPENT: \(home.statSpent.label)")
        XCTAssertTrue(home.statBudget.label.contains("$744.51"), "BUDGET: \(home.statBudget.label)")

        // Spec: "three cards". The standard data has two lists you can buy on (Tommy's, Jordan's) and one
        // of your own, which lives in its own section.
        XCTAssertTrue(home.sectionShopping.exists, "dashboard.sectionShopping is missing")
        let child = home.card(id: "mock-list-child")
        let member = home.card(id: "mock-list-member")
        XCTAssertTrue(child.exists && member.exists, "a shopping card is missing")
        XCTAssertGreaterThan(child.frame.minY, home.sectionShopping.frame.minY)
        XCTAssertGreaterThan(member.frame.minY, home.sectionShopping.frame.minY)
        XCTAssertTrue(home.sectionOwn.exists)
        XCTAssertTrue(home.card(id: "mock-list-self").exists, "the own list card is missing")
        XCTAssertTrue(DashboardHomeScreen.areOrderedTopDown([home.sectionShopping, home.sectionOwn]))
    }

    @MainActor
    func testDSH1_plusButtonOpensCreateList() throws {
        let home = launchDashboard(fixture: "standard")
        XCTAssertTrue(home.newButton.exists, "dashboard.new is missing")
        home.newButton.tap()
        XCTAssertTrue(CreateListScreen(app: home.app).waitUntilVisible(), "The Create list form did not open")
    }

    // MARK: DSH-2 fresh

    @MainActor
    func testDSH2_fresh_nothingBoughtShowsRule5AndBoughtZero() throws {
        let home = launchDashboard(fixture: "dashFresh")
        XCTAssertTrue(home.sentence.label.contains("You haven't bought anything yet"), "sentence: \(home.sentence.label)")
        XCTAssertTrue(home.sentence.label.contains("Open a list when you're ready to shop."))
        XCTAssertTrue(home.statBought.label.contains("0"), "BOUGHT: \(home.statBought.label)")
        XCTAssertTrue(home.statSpent.label.contains("$0.00"), "SPENT: \(home.statSpent.label)")
    }

    // MARK: DSH-3 near

    @MainActor
    func testDSH3_near_warnChipCellAndTag() throws {
        let home = launchDashboard(fixture: "dashNear")
        XCTAssertTrue(home.sentence.label.contains("You've used 91% of your budget"), "sentence: \(home.sentence.label)")
        XCTAssertTrue(home.sentence.label.contains("$90.00 left."))
        XCTAssertTrue(home.sentence.label.contains("Near limit"), "the warn chip words are missing")
        XCTAssertTrue(home.statBudget.label.contains("$90.00"), "BUDGET: \(home.statBudget.label)")

        let tommyTag = home.tag(id: "mock-list-child")
        XCTAssertTrue(tommyTag.exists, "Tommy's list has no tag")
        XCTAssertEqual(tommyTag.label, "Near limit")
        XCTAssertFalse(home.tag(id: "mock-list-member").exists, "Jordan's list must have no tag")

        // Contract: the tag is its own element (a sibling of the card, not inside it), and the card's
        // label is "NAME. TITLE." with no tag text.
        let card = home.card(id: "mock-list-child")
        XCTAssertTrue(card.exists)
        XCTAssertFalse(
            card.descendants(matching: .any)[UITestIdentifiers.Dashboard.tag(id: "mock-list-child")].exists,
            "the tag is inside the card element; it must be a sibling"
        )
        XCTAssertFalse(card.label.contains("Near limit"), "the card label carries the tag text: \(card.label)")
    }

    @MainActor
    func testDSH3_near_noSearchFilterOrSwipeActionOnTheScreen() throws {
        let home = launchDashboard(fixture: "dashNear")
        // The OLD screen's elements are gone. The check is on the old identifiers and on the kinds of
        // control, not on "no segmented control at all": S5 adds a native segmented view switch, which
        // must not make this test fail.
        XCTAssertEqual(home.app.searchFields.count, 0, "a search field exists on the dashboard")
        let filter = home.app.buttons.matching(NSPredicate(format: "label CONTAINS[c] %@", "filter"))
        XCTAssertEqual(filter.count, 0, "a filter control exists on the dashboard")
        let filterMenus = home.app.menuButtons.matching(NSPredicate(format: "label CONTAINS[c] %@", "filter"))
        XCTAssertEqual(filterMenus.count, 0, "a filter menu exists on the dashboard")
        let retired = home.app.descendants(matching: .any).matching(NSPredicate(
            format: "identifier == %@ OR identifier BEGINSWITH %@ OR identifier == %@",
            UITestIdentifiers.Dashboard.Retired.segmentPicker,
            UITestIdentifiers.Dashboard.Retired.listRowPrefix,
            UITestIdentifiers.Dashboard.Retired.newListButton
        ))
        XCTAssertEqual(retired.count, 0, "an element of the old dashboard (segment picker, list row, old plus) exists")

        // A swipe from the right on a card must not reveal an Archive or Delete action. The action
        // would appear without delay (animations are off), so the check right after the swipe is fair.
        home.card(id: "mock-list-child").swipeLeft()
        let actions = home.app.buttons.matching(NSPredicate(format: "label IN %@", ["Archive", "Delete"]))
        XCTAssertEqual(actions.count, 0, "a swipe action exists on a dashboard card")
    }

    // MARK: DSH-4 over, DSH-4b over total

    @MainActor
    func testDSH4_over_alertChipOverByTagAndNegativeBudgetCell() throws {
        let home = launchDashboard(fixture: "dashOver")
        let sentence = home.sentence.label
        XCTAssertTrue(sentence.contains("You're $30.00 over budget for Jordan Sample"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("limit is $300.00") && sentence.contains("$330.00"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Over budget"), "the alert chip words are missing")

        XCTAssertEqual(home.tag(id: "mock-list-member").label, "Over by $30.00")
        XCTAssertEqual(home.tag(id: "mock-list-child").label, "Near limit")
        XCTAssertTrue(home.statBudget.label.contains("-$160.00"), "BUDGET: \(home.statBudget.label)")
        XCTAssertTrue(home.statBudget.label.contains("over $1,000.00"), "BUDGET: \(home.statBudget.label)")
    }

    @MainActor
    func testDSH4b_overTotal_alertChipAndOverYourBudgetSentence() throws {
        let home = launchDashboard(fixture: "dashOverTotal")
        let sentence = home.sentence.label
        XCTAssertTrue(sentence.contains("You're $24.99 over your budget"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("You've spent $224.99 of $200.00."), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Over budget"))
        XCTAssertTrue(home.statBudget.label.contains("-$24.99"), "BUDGET: \(home.statBudget.label)")
        // Nobody is over: no Over by tag anywhere.
        let overTags = home.tags.matching(NSPredicate(format: "label BEGINSWITH %@", "Over by"))
        XCTAssertEqual(overTags.count, 0, "an Over by tag is shown although nobody is over their limit")
    }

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
