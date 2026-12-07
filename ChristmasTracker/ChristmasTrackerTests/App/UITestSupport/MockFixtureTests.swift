//
//  MockFixtureTests.swift
//  ChristmasTrackerTests
//
//  UT1b (criterion C): the named mock data sets selected by `-mockFixture`.
//
//  Contract used here (member names chosen by the test-writer; the implementer adds exactly these):
//    MockFixture.makeListRepository() -> MockListRepository
//        standard          -> MockListRepository()                              (3 default lists)
//        allListScenarios  -> MockListRepository(includeAllScenarios: true)     (7 lists, adds viewer,
//                                                                                public and archived)
//        budgetNearLimit   -> same lists as standard
//        emptyLists        -> no lists
//    MockFixture.makeItemRepository() -> MockItemRepository
//        every fixture except emptyLists uses the default item seed; emptyLists uses an empty seed
//        (`MockItemRepository(seed: [])`).
//    MockFixture.makeBudgetStore(currentYear: Int) -> MockBudgetStore
//        standard / allListScenarios -> today's seed (Tommy 150.50 of 600, Jordan 79.99 of 300)
//        budgetNearLimit -> a seed where one person has spent >= 90% of their limit and one is over it
//  The new `seed:` parameters (MockItemRepository.init(seed:), MockBudgetStore.init(seed:)) are optional,
//  default nil, and nil keeps today's hard-coded data.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Mock fixture Tests")
struct MockFixtureTests {

    private static let year = 2026
    private static let ninety = Decimal(9) / 10

    // MARK: The enum

    @Test("raw values equal the case names")
    func rawValues() {
        #expect(MockFixture.standard.rawValue == "standard")
        #expect(MockFixture.allListScenarios.rawValue == "allListScenarios")
        #expect(MockFixture.budgetNearLimit.rawValue == "budgetNearLimit")
        #expect(MockFixture.emptyLists.rawValue == "emptyLists")
    }

    // DSH1-S3: the four original fixtures plus the fourteen dashboard fixtures (DashboardFixtureLaunchTests).
    // LST1-6c fix round: 21 with `listItemsError` (the first items load throws, the next answers).
    // LST1-7: 22 with `listMembers` (a co-owned owner list; the first member Remove throws).
    // LST1-8: 23 with `purchaseError` (the first record-purchase call throws a server error).
    // LST1-9: 26 with `listScenarios`, `listOlderYear` and `listActionErrors` (ListScenarioFixtureTests).
    // FRM1-3: 27 with `createListErrors`. FRM1-5: 28 with `itemFormErrors` (the first item create throws; two linked items).
    @Test("there are exactly twenty-six fixtures")
    func caseCount() {
        #expect(MockFixture.allCases.count == 28)
        #expect(Set(MockFixture.allCases.map(\.rawValue)).count == 28)
        #expect(Set(MockFixture.allCases.map(\.rawValue)).isSuperset(of: ["listScenarios", "listOlderYear", "listActionErrors"]))
        #expect(Set(MockFixture.allCases.map(\.rawValue)).contains("purchaseError"))
        #expect(Set(MockFixture.allCases.map(\.rawValue)).contains("listMembers"))
        #expect(Set(MockFixture.allCases.map(\.rawValue)).contains("listItemsError"))
        #expect(Set(MockFixture.allCases.map(\.rawValue)).contains("dashFullError"))
        #expect(Set(MockFixture.allCases.map(\.rawValue)).contains("childrenFullError"))
    }

    @Test("raw values round trip", arguments: MockFixture.allCases)
    func roundTrip(fixture: MockFixture) {
        #expect(MockFixture(rawValue: fixture.rawValue) == fixture)
    }

    // MARK: Lists

    @Test("standard lists are today's three default lists (regression guard)")
    func standardLists() async throws {
        let fixtureLists = try await MockFixture.standard.makeListRepository().fetchLists()
        let defaultLists = try await MockListRepository().fetchLists()
        #expect(fixtureLists.count == 3)
        #expect(fixtureLists.map(\.id) == defaultLists.map(\.id))
        #expect(fixtureLists.map(\.id) == ["mock-list-child", "mock-list-self", "mock-list-member"])
    }

    @Test("allListScenarios includes the viewer, public and archived lists")
    func allScenariosLists() async throws {
        let lists = try await MockFixture.allListScenarios.makeListRepository().fetchLists()
        let ids = lists.map(\.id)
        #expect(ids.contains("mock-list-viewer"))
        #expect(ids.contains("mock-list-public"))
        #expect(ids.contains("mock-list-archived"))
        #expect(lists.contains { $0.status == .archived })
        #expect(lists.count == 7)
        let direct = try await MockListRepository(includeAllScenarios: true).fetchLists()
        #expect(ids == direct.map(\.id))
    }

    @Test("emptyLists returns no lists")
    func emptyListsFixture() async throws {
        let lists = try await MockFixture.emptyLists.makeListRepository().fetchLists()
        #expect(lists.isEmpty)
    }

    @Test("budgetNearLimit keeps the standard lists")
    func budgetNearLimitLists() async throws {
        let lists = try await MockFixture.budgetNearLimit.makeListRepository().fetchLists()
        #expect(lists.count == 3)
    }

    // MARK: Items

    @Test("the item repository accepts an explicit empty seed")
    func emptyItemSeed() async throws {
        let repository = MockItemRepository(seed: [])
        let items = try await repository.fetchItems(listId: "mock-list-child")
        #expect(items.isEmpty)
    }

    @Test("a nil seed keeps today's items")
    func nilItemSeed() async throws {
        let seeded = try await MockItemRepository(seed: nil).fetchItems(listId: "mock-list-child")
        let plain = try await MockItemRepository().fetchItems(listId: "mock-list-child")
        #expect(!plain.isEmpty)
        #expect(seeded.map(\.id) == plain.map(\.id))
    }

    @Test("standard items equal the default items")
    func standardItems() async throws {
        let fixture = try await MockFixture.standard.makeItemRepository().fetchItems(listId: "mock-list-child")
        let plain = try await MockItemRepository().fetchItems(listId: "mock-list-child")
        #expect(fixture.map(\.id) == plain.map(\.id))
    }

    @Test("emptyLists has no items")
    func emptyListsItems() async throws {
        let items = try await MockFixture.emptyLists.makeItemRepository().fetchItems(listId: "mock-list-child")
        #expect(items.isEmpty)
    }

    // MARK: Budgets

    @Test("standard budget figures are unchanged: Tommy 150.50 of 600, Jordan 79.99 of 300")
    func standardBudget() async throws {
        // DSH1-S3: emptyLists left this group: it now has zero spend and no budget (see DashboardFixtureContractTests).
        for fixture in [MockFixture.standard, .allListScenarios] {
            let store = fixture.makeBudgetStore(currentYear: Self.year)
            let budget = try await store.budget(year: Self.year)
            #expect(budget.totalBudget == 1000, "\(fixture)")
            let tommy = try #require(budget.recipients.first { $0.recipientName == "Tommy D." }, "\(fixture)")
            let jordan = try #require(budget.recipients.first { $0.recipientName == "Jordan Sample" }, "\(fixture)")
            #expect(tommy.spent == Decimal(string: "150.50"), "\(fixture)")
            #expect(tommy.maxSpend == 600, "\(fixture)")
            #expect(jordan.spent == Decimal(string: "79.99"), "\(fixture)")
            #expect(jordan.maxSpend == 300, "\(fixture)")
            #expect(budget.recipients.count == 2, "\(fixture)")
        }
    }

    @Test("the default store equals the standard fixture store")
    func defaultStoreMatches() async throws {
        let fixture = await MockFixture.standard.makeBudgetStore(currentYear: Self.year).allBudgets()
        let plain = await MockBudgetStore(currentYear: Self.year).allBudgets()
        #expect(fixture == plain)
    }

    @Test("budgetNearLimit has one person at 90 percent or more and one over their limit")
    func nearLimitBudget() async throws {
        let store = MockFixture.budgetNearLimit.makeBudgetStore(currentYear: Self.year)
        let budget = try await store.budget(year: Self.year)
        let near = budget.recipients.filter { $0.maxSpend > 0 && $0.spent / $0.maxSpend >= Self.ninety && $0.spent <= $0.maxSpend }
        let over = budget.recipients.filter { $0.spent > $0.maxSpend }
        #expect(!near.isEmpty, "expected a person at 90 percent or more of their limit")
        #expect(!over.isEmpty, "expected a person over their limit")
        #expect(over.allSatisfy { $0.isOverBudget && $0.overage > 0 })
    }

    @Test("budgetNearLimit statistics agree with the budget")
    func nearLimitStats() async throws {
        let store = MockFixture.budgetNearLimit.makeBudgetStore(currentYear: Self.year)
        let stats = await store.yearStats(year: Self.year)
        let rows = try #require(stats.budget).recipients
        #expect(rows.contains { $0.remaining < 0 })
        #expect(rows.contains { $0.budget > 0 && $0.spent / $0.budget >= Self.ninety && $0.remaining >= 0 })
    }
}
