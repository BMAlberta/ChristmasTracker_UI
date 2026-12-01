//
//  DashboardSentenceTests.swift
//  ChristmasTrackerTests
//
//  DSH-2 / spec 3.3 v2: the header state sentence, first matching rule wins. Pure: lists and stats in,
//  words out. Money is formatted with MoneyText (USD, en_US here).
//  Contract: DashboardSentence.make(lists:stats:currencyCode:locale:) and
//  DashboardSentence.greeting(firstName:).
//  Scenario IDs: DSH-1 (rule 7/8), DSH-2 (rule 5), DSH-3 (rule 6), DSH-4 (rule 4), DSH-4b, DSH-8
//  (rules 2/3), DSH-9 (rule 1), DSH-16 (rule 3b), DSH-17 (rule 3c).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard sentence Tests")
struct DashboardSentenceTests {

    typealias F = DashboardFixtures

    private func make(_ lists: [GiftList], _ stats: StatsYear?) -> DashboardSentence {
        DashboardSentence.make(lists: lists, stats: stats, currencyCode: F.usd, locale: F.enUS)
    }

    private let shop = [F.buyable("b1")]

    private func expect(
        _ sentence: DashboardSentence, _ headline: String, _ supporting: String,
        tone: DashboardTone = .none, chip: String? = nil, icon: String? = nil,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        #expect(sentence.headline == headline, sourceLocation: sourceLocation)
        #expect(sentence.supporting == supporting, sourceLocation: sourceLocation)
        #expect(sentence.tone == tone, sourceLocation: sourceLocation)
        #expect(sentence.chipText == chip, sourceLocation: sourceLocation)
        let expectedIcon: String
        switch tone {
        case .none: expectedIcon = AppIcons.calm
        case .warn: expectedIcon = AppIcons.warning
        case .alert: expectedIcon = AppIcons.alert
        }
        #expect(sentence.iconName == (icon ?? expectedIcon), sourceLocation: sourceLocation)
    }

    // MARK: - Rule 1 (DSH-9)

    @Test("DSH-9 rule 1: no lists at all, with or without stats")
    func rule1() {
        let copy = ("Let's start your first list", "Make a list for someone you're shopping for, or a wish list of your own.")
        expect(make([], nil), copy.0, copy.1)
        expect(make([], F.stats()), copy.0, copy.1)
    }

    // MARK: - Rule 3c (DSH-17)

    @Test("DSH-17 rule 3c: only archived lists, of any kind")
    func rule3c() {
        let copy = ("Nothing active right now", "Archived lists are linked below. Start a new list any time.")
        expect(make([F.archived("a1")], nil), copy.0, copy.1)
        expect(make([F.archived("a1"), F.archived("a2")], F.stats()), copy.0, copy.1)
        expect(make([F.own("o1", status: .archived)], nil), copy.0, copy.1)
        expect(make([F.following("f1", status: .archived)], nil), copy.0, copy.1)
    }

    @Test("rules 1 and 3c are checked before rules 2 and 3 and before any money rule")
    func rule1And3cFirst() {
        let over = F.stats(total: "100.00", spent: "500.00", people: [F.person("p-old", "Olga", limit: "10.00", spent: "50.00")])
        expect(make([F.archived("a1")], over), "Nothing active right now",
               "Archived lists are linked below. Start a new list any time.")
        expect(make([], over), "Let's start your first list",
               "Make a list for someone you're shopping for, or a wish list of your own.")
    }

    // MARK: - Rules 2 and 3 (DSH-8)

    @Test("DSH-8 rule 2: own list, nobody shopping, not shared")
    func rule2() {
        expect(make([F.own(members: 0)], nil), "Invite family to your list",
               "Share it so they can start shopping. Add more items any time.")
    }

    @Test("DSH-8 rule 3: own list shared with at least one person")
    func rule3() {
        expect(make([F.own(members: 1)], nil), "Your list is ready", "Add more items any time.")
        expect(make([F.own(members: 4)], F.stats()), "Your list is ready", "Add more items any time.")
    }

    @Test("a draft own list is treated as active")
    func draftOwnIsActive() {
        expect(make([F.own(members: 0, status: .draft)], nil), "Invite family to your list",
               "Share it so they can start shopping. Add more items any time.")
    }

    @Test("archived lists do not change rules 2 and 3")
    func archivedIgnoredForOwn() {
        expect(make([F.own(members: 0), F.archived("a1")], nil), "Invite family to your list",
               "Share it so they can start shopping. Add more items any time.")
        expect(make([F.own(members: 2), F.archived("a1")], nil), "Your list is ready", "Add more items any time.")
    }

    @Test("an archived buyable list does not count as a list you can buy on")
    func archivedBuyableDoesNotCount() {
        expect(make([F.archived("a1"), F.own(members: 0)], F.stats()), "Invite family to your list",
               "Share it so they can start shopping. Add more items any time.")
    }

    @Test("an own list outranks following lists when nothing is buyable (rules 2 and 3 before 3b)")
    func ownBeatsFollowing() {
        expect(make([F.following("f1"), F.own(members: 3)], nil), "Your list is ready", "Add more items any time.")
        expect(make([F.following("f1"), F.own(members: 0)], nil), "Invite family to your list",
               "Share it so they can start shopping. Add more items any time.")
    }

    @Test("an unshared own list does not trigger rule 2 when a list is buyable")
    func buyableBeatsOwn() {
        let sentence = make([F.own(members: 0)] + shop, F.stats(items: 0, spent: "0.00"))
        #expect(sentence.headline == "You haven't bought anything yet")
    }

    // MARK: - Rule 3b (DSH-16)

    @Test("DSH-16 viewer only: rule 3b")
    func rule3b() {
        let copy = ("Nothing to shop for yet", "Lists you follow are below.")
        expect(make([F.following("f1")], nil), copy.0, copy.1)
        expect(make([F.following("f1", coOwner: true)], F.stats()), copy.0, copy.1)
        expect(make([F.following("f1"), F.following("f2", person: "p-w", name: "Wes"), F.archived("a1")], nil), copy.0, copy.1)
    }

    // MARK: - Rule 4 (DSH-4)

    @Test("DSH-4 rule 4: one person over their limit names the person")
    func rule4() {
        let stats = F.stats(spent: "300.00", people: [
            F.person("p-ana", "Ana", limit: "100.00", spent: "130.50"),
            F.person("p-bo", "Bo", limit: "200.00", spent: "169.50")
        ])
        expect(make(shop, stats), "You're $30.50 over budget for Ana",
               "Ana's limit is $100.00 and you've spent $130.50.", tone: .alert, chip: "Over budget")
    }

    @Test("rule 4 names the person with the largest overage")
    func rule4Largest() {
        let stats = F.stats(spent: "400.00", people: [
            F.person("p-ana", "Ana", limit: "100.00", spent: "110.00"),
            F.person("p-bo", "Bo", limit: "100.00", spent: "175.00"),
            F.person("p-cy", "Cy", limit: "100.00", spent: "120.00")
        ])
        expect(make(shop, stats), "You're $75.00 over budget for Bo",
               "Bo's limit is $100.00 and you've spent $175.00.", tone: .alert, chip: "Over budget")
    }

    @Test("rule 4 equal overages: the first person in API order wins")
    func rule4Tie() {
        let stats = F.stats(spent: "400.00", people: [
            F.person("p-ana", "Ana", limit: "100.00", spent: "120.00"),
            F.person("p-bo", "Bo", limit: "50.00", spent: "70.00")
        ])
        expect(make(shop, stats), "You're $20.00 over budget for Ana",
               "Ana's limit is $100.00 and you've spent $120.00.", tone: .alert, chip: "Over budget")
        let reversed = F.stats(spent: "400.00", people: [
            F.person("p-bo", "Bo", limit: "50.00", spent: "70.00"),
            F.person("p-ana", "Ana", limit: "100.00", spent: "120.00")
        ])
        expect(make(shop, reversed), "You're $20.00 over budget for Bo",
               "Bo's limit is $50.00 and you've spent $70.00.", tone: .alert, chip: "Over budget")
    }

    @Test("rule 4 looks at every budget recipient, not only people with a list")
    func rule4IgnoresLists() {
        let stats = F.stats(spent: "300.00", people: [F.person("p-nobody", "Nia", limit: "10.00", spent: "25.25")])
        expect(make(shop, stats), "You're $15.25 over budget for Nia",
               "Nia's limit is $10.00 and you've spent $25.25.", tone: .alert, chip: "Over budget")
    }

    @Test("rule 4 beats rule 4b when a person and the total are both over")
    func rule4BeatsTotal() {
        let stats = F.stats(total: "100.00", spent: "300.00", people: [F.person("p-ana", "Ana", limit: "50.00", spent: "60.00")])
        #expect(make(shop, stats).headline == "You're $10.00 over budget for Ana")
    }

    @Test("rule 4 ignores a person exactly at the limit and a person with a zero limit")
    func rule4Boundaries() {
        let stats = F.stats(spent: "300.00", people: [
            F.person("p-ana", "Ana", limit: "100.00", spent: "100.00"),
            F.person("p-bo", "Bo", limit: "0.00", spent: "40.00")
        ])
        let sentence = make(shop, stats)
        #expect(sentence.tone != .alert)
        #expect(sentence.chipText != "Over budget")
    }

    @Test("rule 4 needs a list you can buy on; otherwise the list rules apply")
    func rule4NeedsBuyable() {
        let stats = F.stats(spent: "300.00", people: [F.person("p-ana", "Ana", limit: "100.00", spent: "130.50")])
        expect(make([F.own(members: 2)], stats), "Your list is ready", "Add more items any time.")
        expect(make([F.following("f1")], stats), "Nothing to shop for yet", "Lists you follow are below.")
    }

    // MARK: - Rule 4b (DSH-4b)

    @Test("DSH-4b rule 4b: the total budget is exceeded and no person is over")
    func rule4b() {
        let stats = F.stats(total: "1000.00", spent: "1050.00", people: [F.person("p-ana", "Ana", limit: "600.00", spent: "500.00")])
        expect(make(shop, stats), "You're $50.00 over your budget",
               "You've spent $1,050.00 of $1,000.00.", tone: .alert, chip: "Over budget")
    }

    @Test("rule 4b is not used when the total is exactly spent")
    func rule4bBoundary() {
        let sentence = make(shop, F.stats(total: "500.00", spent: "500.00"))
        #expect(sentence.tone != .alert)
    }

    // MARK: - Rule 5 (DSH-2)

    @Test("DSH-2 rule 5: nothing bought yet, with a budget")
    func rule5() {
        expect(make(shop, F.stats(items: 0, total: "1000.00", spent: "0.00")), "You haven't bought anything yet",
               "Open a list when you're ready to shop.")
    }

    @Test("rule 5: nothing bought, no budget, and nil stats")
    func rule5NoBudget() {
        expect(make(shop, F.stats(items: 0, total: nil, spent: "0.00")), "You haven't bought anything yet",
               "Open a list when you're ready to shop.")
        expect(make(shop, nil), "You haven't bought anything yet", "Open a list when you're ready to shop.")
    }

    @Test("rule 5 is checked before 6 and 7: a 100% budget with zero items still reads rule 5")
    func rule5BeforeBudgetRules() {
        let sentence = make(shop, F.stats(items: 0, total: "100.00", spent: "95.00"))
        #expect(sentence.headline == "You haven't bought anything yet")
        #expect(sentence.tone == .none)
        #expect(sentence.chipText == nil)
    }

    // MARK: - Rule 6 (DSH-3)

    @Test("DSH-3 rule 6: exactly 90 percent is near the limit")
    func rule6Exactly90() {
        expect(make(shop, F.stats(total: "1000.00", spent: "900.00")), "You've used 90% of your budget",
               "$100.00 left.", tone: .warn, chip: "Near limit")
    }

    @Test("rule 6: 899.99 of 1000 is not near the limit and reads rule 7")
    func rule6Below90() {
        expect(make(shop, F.stats(total: "1000.00", spent: "899.99")), "$100.01 left in your budget",
               "You've spent $899.99 of $1,000.00.")
    }

    @Test("rule 6 rounds the percentage down: 91.9 percent reads 91")
    func rule6RoundsDown() {
        expect(make(shop, F.stats(total: "1000.00", spent: "919.00")), "You've used 91% of your budget",
               "$81.00 left.", tone: .warn, chip: "Near limit")
        expect(make(shop, F.stats(total: "1000.00", spent: "999.99")), "You've used 99% of your budget",
               "$0.01 left.", tone: .warn, chip: "Near limit")
    }

    @Test("rule 6: exactly 100 percent is not over")
    func rule6Exactly100() {
        expect(make(shop, F.stats(total: "1000.00", spent: "1000.00")), "You've used 100% of your budget",
               "$0.00 left.", tone: .warn, chip: "Near limit")
    }

    @Test("rule 6 fires on the total only: a person near their limit does not")
    func rule6TotalOnly() {
        let stats = F.stats(total: "1000.00", spent: "100.00", people: [F.person("p-ana", "Ana", limit: "100.00", spent: "95.00")])
        #expect(make(shop, stats).headline == "$900.00 left in your budget")
    }

    // MARK: - Rule 7 (DSH-1)

    @Test("DSH-1 rule 7: budget set, plenty left, money with cents and grouping")
    func rule7() {
        expect(make(shop, F.stats(total: "1000.00", spent: "250.25")), "$749.75 left in your budget",
               "You've spent $250.25 of $1,000.00.")
        expect(make(shop, F.stats(total: "12345.50", spent: "1.50")), "$12,344.00 left in your budget",
               "You've spent $1.50 of $12,345.50.")
    }

    // MARK: - Rule 8 (DSH-1)

    @Test("DSH-1 rule 8: no budget, plural and singular gifts")
    func rule8() {
        expect(make(shop, F.stats(items: 3, total: nil, spent: "45.50")), "You've spent $45.50 on 3 gifts",
               "Set a budget in Stats to keep track.")
        expect(make(shop, F.stats(items: 1, total: nil, spent: "20.00")), "You've spent $20.00 on 1 gift",
               "Set a budget in Stats to keep track.")
    }

    @Test("rule 8: a budget of 0 is guarded and treated as no budget")
    func rule8ZeroTotal() {
        expect(make(shop, F.stats(items: 2, total: "0.00", spent: "30.00")), "You've spent $30.00 on 2 gifts",
               "Set a budget in Stats to keep track.")
        expect(make(shop, F.stats(items: 2, total: "0.00", spent: "0.00")), "You've spent $0.00 on 2 gifts",
               "Set a budget in Stats to keep track.")
    }

    @Test("gifts counts itemsPurchased, not purchases")
    func giftsIsItemsPurchased() {
        let stats = BudgetFixtures.statsYear(year: F.year, totalSpent: "10.00", itemsPurchased: 7, purchaseCount: 2, budget: nil)
        #expect(make(shop, stats).headline == "You've spent $10.00 on 7 gifts")
    }

    // MARK: - Mixed lists and locale

    @Test("a mixed set of lists with a buyable list reaches the money rules")
    func mixedReachesMoneyRules() {
        let lists = [F.own(members: 0), F.following("f1"), F.archived("a1")] + shop
        #expect(make(lists, F.stats(total: "1000.00", spent: "250.25")).headline == "$749.75 left in your budget")
    }

    @Test("money follows the injected currency and locale")
    func localeInjected() {
        let sentence = DashboardSentence.make(
            lists: shop, stats: F.stats(total: "1000.00", spent: "250.25"),
            currencyCode: "EUR", locale: Locale(identifier: "de_DE")
        )
        #expect(sentence.headline.contains("749,75"))
        #expect(sentence.headline.contains("€"))
    }

    // MARK: - Greeting

    @Test("greeting is Hi, NAME and plain Hi when the name is missing or blank")
    func greeting() {
        #expect(DashboardSentence.greeting(firstName: "Brian") == "Hi, Brian")
        #expect(DashboardSentence.greeting(firstName: nil) == "Hi")
        #expect(DashboardSentence.greeting(firstName: "") == "Hi")
        #expect(DashboardSentence.greeting(firstName: "   ") == "Hi")
    }
}
