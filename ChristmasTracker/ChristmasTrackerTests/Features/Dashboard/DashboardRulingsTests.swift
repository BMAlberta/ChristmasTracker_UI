//
//  DashboardRulingsTests.swift
//  ChristmasTrackerTests
//
//  DSH-2 (implementer): tests for the orchestrator's rulings that the test-writer's suites do not
//  cover: done entries carry the limit tag and edge, a zero limit has no spend figure, the greeting
//  trims, the rule order, "left" comes from the server's remaining, defensive nil counts, own entry
//  identity, and statsYear (not stats.year) governing the year rule.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard rulings Tests")
struct DashboardRulingsTests {

    typealias F = DashboardFixtures

    private func content(_ lists: [GiftList], _ stats: StatsYear?, year: Int = F.year) -> DashboardContent {
        DashboardContent.make(lists: lists, stats: stats, statsYear: year, currencyCode: F.usd, locale: F.enUS)
    }

    private func sentence(_ lists: [GiftList], _ stats: StatsYear?) -> DashboardSentence {
        DashboardSentence.make(lists: lists, stats: stats, currencyCode: F.usd, locale: F.enUS)
    }

    private func firstEntry(_ content: DashboardContent, _ kind: DashboardSectionKind) throws -> DashboardEntry {
        try #require(content.sections.first { $0.kind == kind }?.entries.first)
    }

    // MARK: - Ruling 6: done entries get the tag and the edge, never spend figures

    @Test("ruling 6: a done entry over its limit carries Over by and the alert edge, detail stays All bought")
    func doneOver() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "100.00", spent: "130.50")])
        let done = F.buyable("d1", person: "p-ana", name: "Ana", items: 5, bought: 5)
        let entry = try firstEntry(content([done], stats), .done)
        #expect(entry.tag?.text == "Over by $30.50")
        #expect(entry.edge == .alert)
        #expect(entry.detail == .quiet(.allBought))
    }

    @Test("ruling 6: a done entry near its limit carries Near limit and the warn edge")
    func doneNear() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "100.00", spent: "95.00")])
        let entry = try firstEntry(content([F.buyable("d1", items: 5, bought: 5)], stats), .done)
        #expect(entry.tag == TagState.nearLimit)
        #expect(entry.edge == .warn)
        #expect(entry.detail == .quiet(.allBought))
    }

    @Test("ruling 6: a done entry from an earlier year has no tag and no edge")
    func doneOlderYear() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "100.00", spent: "130.50")])
        let old = F.buyable("d1", items: 5, bought: 5, year: F.year - 1)
        let entry = try firstEntry(content([old], stats), .done)
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
    }

    // MARK: - Ruling 7: a limit of 0

    @Test("ruling 7: a zero limit gives no tag, no edge and no spent of limit")
    func zeroLimitNoSpendFigure() throws {
        let stats = F.stats(people: [F.person("p-ana", "Ana", limit: "0.00", spent: "20.00")])
        let entry = try firstEntry(content([F.buyable("s1")], stats), .shopping)
        #expect(entry.tag == nil)
        #expect(entry.edge == .none)
        guard case .counts(let counts) = entry.detail else {
            Issue.record("expected counts")
            return
        }
        #expect(counts.spentOfLimit == nil)
    }

    // MARK: - Ruling 8: greeting trims

    @Test("ruling 8: the greeting trims surrounding whitespace")
    func greetingTrims() {
        #expect(DashboardSentence.greeting(firstName: "  Ana ") == "Hi, Ana")
        #expect(DashboardSentence.greeting(firstName: "\nBo\t") == "Hi, Bo")
    }

    // MARK: - Ruling 9: rule order

    @Test("ruling 9: a person over their limit wins over bought nothing (4 before 5)")
    func rule4BeforeRule5() {
        let stats = F.stats(items: 0, spent: "130.50", people: [F.person("p-ana", "Ana", limit: "100.00", spent: "130.50")])
        #expect(sentence([F.buyable("b1")], stats).headline == "You're $30.50 over budget for Ana")
    }

    @Test("ruling 9: the total over budget wins over bought nothing (4b before 5)")
    func rule4bBeforeRule5() {
        let stats = F.stats(items: 0, total: "100.00", spent: "150.00")
        #expect(sentence([F.buyable("b1")], stats).headline == "You're $50.00 over your budget")
    }

    @Test("ruling 9: rule 1 applies only when there are no lists at all (archived lists are rule 3c, not rule 1)")
    func rule1OnlyWithoutAnyList() {
        #expect(sentence([F.archived("a1")], nil).headline == "Nothing active right now")
        #expect(sentence([], nil).headline == "Let's start your first list")
    }

    // MARK: - Ruling 10: "left" is the server's remaining; the percentage is computed

    @Test("ruling 10: rules 6 and 7 and the budget cell use remaining from the API")
    func leftIsServerRemaining() {
        func budget(spent: String, remaining: String) -> StatsYear {
            let plan = StatsBudget(
                totalBudget: F.dec("1000.00"), totalSpent: F.dec(spent), remaining: F.dec(remaining), recipients: []
            )
            return BudgetFixtures.statsYear(
                year: F.year, totalSpent: spent, itemsPurchased: 3, purchaseCount: 3, budget: plan
            )
        }
        let shop = [F.buyable("b1")]
        let seven = budget(spent: "250.00", remaining: "700.00")
        #expect(sentence(shop, seven).headline == "$700.00 left in your budget")
        #expect(DashboardStatCells.make(stats: seven, currencyCode: F.usd, locale: F.enUS).budget.value == "$700.00")

        let six = budget(spent: "920.00", remaining: "75.00")
        let near = sentence(shop, six)
        #expect(near.headline == "You've used 92% of your budget")
        #expect(near.supporting == "$75.00 left.")
        #expect(DashboardStatCells.make(stats: six, currencyCode: F.usd, locale: F.enUS).budget.value == "$75.00")
    }

    // MARK: - Ruling 11: defensive counts

    @Test("ruling 11: a buyable list with items but a nil purchased count is a quiet No items yet entry")
    func nilPurchasedCount() throws {
        let list = F.buyable("s1", items: 5, bought: nil)
        let entry = try firstEntry(content([list], nil), .shopping)
        #expect(entry.detail == .quiet(.noItemsYet))
    }

    @Test("ruling 11: a buyable list with a nil item count and a purchased count is a quiet No items yet entry")
    func nilItemCount() throws {
        let list = F.buyable("s1", items: nil, bought: 2)
        let entry = try firstEntry(content([list], nil), .shopping)
        #expect(entry.detail == .quiet(.noItemsYet))
    }

    // MARK: - Ruling 5: own entry identity

    @Test("ruling 5: an own entry carries the recipient's name and first letter")
    func ownIdentity() throws {
        let entry = try firstEntry(content([F.own("o1")], nil), .own)
        #expect(entry.displayName == "Me Myself")
        #expect(entry.initial == "M")
        #expect(entry.personID == "p-me")
        #expect(entry.listTitle == "My Wish List")
    }

    // MARK: - Ruling 12: statsYear governs, stats.year is ignored

    @Test("ruling 12: stats.year is ignored; the statsYear argument alone decides")
    func statsYearOnly() throws {
        // stats say 2040, the list and the argument say the test year: the rule applies.
        let stats = F.stats(year: 2040, people: [F.person("p-ana", "Ana", limit: "100.00", spent: "150.00")])
        let entry = try firstEntry(content([F.buyable("s1", year: F.year)], stats, year: F.year), .shopping)
        #expect(entry.tag?.text == "Over by $50.00")
    }
}
