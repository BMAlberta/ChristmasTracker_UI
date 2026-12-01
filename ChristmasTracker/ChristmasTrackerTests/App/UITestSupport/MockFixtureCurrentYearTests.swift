//
//  MockFixtureCurrentYearTests.swift
//  ChristmasTrackerTests
//
//  DSH-2 / DSH-1-0 report section 4 (year dependence): the mock lists take their year from the same
//  injected current year as the mock budget store, so the year rule holds on any date.
//    MockFixture.makeListRepository(currentYear: Int)
//        every non-archived mock list gets year == currentYear; the archived list of allListScenarios
//        gets currentYear - 1. The no-argument form keeps today's behaviour (2026 lists, archived 2025).
//    MockFixture.makeBudgetStore(currentYear:) already exists.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Mock fixture current year Tests")
struct MockFixtureCurrentYearTests {

    private static let year = 2031

    @Test("standard lists carry the injected year", arguments: [MockFixture.standard, .budgetNearLimit])
    func standardYear(fixture: MockFixture) async throws {
        let lists = try await fixture.makeListRepository(currentYear: Self.year).fetchLists()
        #expect(lists.count == 3)
        #expect(lists.allSatisfy { $0.year == Self.year })
    }

    @Test("allListScenarios lists carry the injected year and the archived list the year before")
    func allScenariosYear() async throws {
        let lists = try await MockFixture.allListScenarios.makeListRepository(currentYear: Self.year).fetchLists()
        #expect(lists.count == 7)
        let archived = lists.filter { $0.status == .archived }
        #expect(archived.map(\.id) == ["mock-list-archived"])
        #expect(archived.allSatisfy { $0.year == Self.year - 1 })
        let active = lists.filter { $0.status != .archived }
        #expect(active.count == 6)
        #expect(active.allSatisfy { $0.year == Self.year })
    }

    @Test("the ids and order of the lists do not change with the year")
    func idsUnchanged() async throws {
        let plain = try await MockFixture.allListScenarios.makeListRepository().fetchLists()
        let seeded = try await MockFixture.allListScenarios.makeListRepository(currentYear: Self.year).fetchLists()
        #expect(seeded.map(\.id) == plain.map(\.id))
        #expect(seeded.map(\.capabilities) == plain.map(\.capabilities))
    }

    @Test("emptyLists stays empty with a year")
    func emptyStaysEmpty() async throws {
        let lists = try await MockFixture.emptyLists.makeListRepository(currentYear: Self.year).fetchLists()
        #expect(lists.isEmpty)
    }

    @Test("the no-argument form keeps today's years (regression guard)")
    func noArgumentUnchanged() async throws {
        let standard = try await MockFixture.standard.makeListRepository().fetchLists()
        #expect(standard.allSatisfy { $0.year == 2026 })
        let scenarios = try await MockFixture.allListScenarios.makeListRepository().fetchLists()
        #expect(scenarios.filter { $0.status != .archived }.allSatisfy { $0.year == 2026 })
        #expect(scenarios.filter { $0.status == .archived }.allSatisfy { $0.year == 2025 })
    }

    @Test("the budget store snapshot year is the injected year")
    func budgetStoreYear() async throws {
        let store = MockFixture.standard.makeBudgetStore(currentYear: Self.year)
        let budgets = await store.allBudgets()
        #expect(budgets.map(\.year) == [Self.year])
        let stats = await store.yearStats(year: Self.year)
        #expect(stats.year == Self.year)
        #expect(stats.budget != nil)
    }

    @Test("DSH-1 mock lists line up with mock stats: the child list gets Tommy's spend and limit")
    func listsMatchStats() async throws {
        let lists = try await MockFixture.standard.makeListRepository(currentYear: Self.year).fetchLists()
        let store = MockFixture.standard.makeBudgetStore(currentYear: Self.year)
        let stats = await store.yearStats(year: Self.year)
        let content = DashboardContent.make(
            lists: lists, stats: stats, statsYear: Self.year, currencyCode: "USD", locale: Locale(identifier: "en_US")
        )
        let shopping = try #require(content.sections.first { $0.kind == .shopping })
        let child = try #require(shopping.entries.first { $0.id == "mock-list-child" })
        guard case .counts(let counts) = child.detail else {
            Issue.record("expected counts on the child list")
            return
        }
        #expect(counts.spentOfLimit == SpentOfLimit(spent: Decimal(string: "150.50") ?? 0, limit: 600))
    }
}
