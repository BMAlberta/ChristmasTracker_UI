//
//  ListDetailBudgetSourceTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-6a: the per-list budget source.
//
//  PROPOSED SIGNATURE (the implementer follows it; file Features/Lists/ViewState/ListDetailBudgetSource.swift):
//
//      nonisolated enum ListDetailBudgetSource {
//          /// Pure. `stats` is what `StatsService.stats(for: detail.year)` returns after
//          /// `await statsService.load(year: detail.year)`; the caller does the loading.
//          static func budget(detail: ListDetail, stats: StatsYear?) -> ListDetailBudget?
//      }
//
//  Rules under test:
//  - nil when `stats` is nil, when `stats.year != detail.year`, when the caller is blind
//    (`!detail.capabilities.canSeeGiftActivity`), when `stats.budget` is nil, or when no
//    `StatsRecipientBudget.recipientId` equals `detail.recipient.id`.
//  - otherwise `ListDetailBudget(limit: row.budget when > 0 else nil, spent: row.spent)`.
//  - No service call, no network, no logging inside the function (so no @Instrumented is needed on
//    it; the async caller that awaits StatsService.load carries it).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("ListDetailBudgetSource")
struct ListDetailBudgetSourceTests {

    private typealias F = ListDetailScreenContentFixtures

    private func row(_ id: String, budget: Decimal, spent: Decimal) -> StatsRecipientBudget {
        StatsRecipientBudget(
            recipientId: id, displayName: "Person \(id)", budget: budget, spent: spent, remaining: budget - spent
        )
    }

    private func stats(year: Int = 2026, rows: [StatsRecipientBudget]?) -> StatsYear {
        let block = rows.map {
            StatsBudget(totalBudget: 500, totalSpent: 200, remaining: 300, recipients: $0)
        }
        return StatsYear(
            year: year, totalSpent: 200, itemsPurchased: 4, purchaseCount: 4,
            spendByRecipient: [], budget: block, availableYears: [year]
        )
    }

    private func detail(caps: ListCapabilities = F.sighted, year: Int = 2026) -> ListDetail {
        F.detail(caps: caps, year: year, recipientID: "r-1")
    }

    @Test("Matching row with a limit")
    func matchingRow() {
        let s = stats(rows: [row("r-2", budget: 50, spent: 5), row("r-1", budget: 150, spent: 80)])
        let result = ListDetailBudgetSource.budget(detail: detail(), stats: s)
        #expect(result == ListDetailBudget(limit: 150, spent: 80))
    }

    @Test("Money keeps its two decimal places")
    func decimals() {
        let s = stats(rows: [row("r-1", budget: Decimal(string: "99.99") ?? 0, spent: Decimal(string: "12.34") ?? 0)])
        let result = ListDetailBudgetSource.budget(detail: detail(), stats: s)
        #expect(result?.limit == Decimal(string: "99.99"))
        #expect(result?.spent == Decimal(string: "12.34"))
    }

    @Test("Row with a limit of zero gives a nil limit and keeps the spend")
    func zeroLimit() {
        let s = stats(rows: [row("r-1", budget: 0, spent: 42)])
        let result = ListDetailBudgetSource.budget(detail: detail(), stats: s)
        #expect(result == ListDetailBudget(limit: nil, spent: 42))
        #expect(result?.activeLimit == nil)
    }

    @Test("The recipient never gets a budget, even with canSeeGiftActivity true")
    func recipientAllTrue() {
        let s = stats(rows: [row("r-1", budget: 150, spent: 80)])
        let caps = ListDetailActionsFixtures.recipientOwnerAllTrue
        #expect(caps.canSeeGiftActivity && caps.isRecipient)
        #expect(ListDetailBudgetSource.budget(detail: detail(caps: caps), stats: s) == nil)
    }

    @Test("A negative budget gives a nil limit and keeps the spend")
    func negativeLimit() {
        let s = stats(rows: [row("r-1", budget: -5, spent: 42)])
        let result = ListDetailBudgetSource.budget(detail: detail(), stats: s)
        #expect(result == ListDetailBudget(limit: nil, spent: 42))
    }

    @Test("Duplicate rows for one recipient: the first wins")
    func duplicateRows() {
        let s = stats(rows: [row("r-1", budget: 100, spent: 10), row("r-1", budget: 999, spent: 500)])
        let result = ListDetailBudgetSource.budget(detail: detail(), stats: s)
        #expect(result == ListDetailBudget(limit: 100, spent: 10))
    }

    @Test("No row for the recipient")
    func noRow() {
        let s = stats(rows: [row("r-2", budget: 100, spent: 10)])
        #expect(ListDetailBudgetSource.budget(detail: detail(), stats: s) == nil)
    }

    @Test("Empty recipient rows")
    func emptyRows() {
        #expect(ListDetailBudgetSource.budget(detail: detail(), stats: stats(rows: [])) == nil)
    }

    @Test("Stats without a budget block")
    func noBlock() {
        #expect(ListDetailBudgetSource.budget(detail: detail(), stats: stats(rows: nil)) == nil)
    }

    @Test("Stats unavailable")
    func statsNil() {
        #expect(ListDetailBudgetSource.budget(detail: detail(), stats: nil) == nil)
    }

    @Test("Blind callers never get a budget, even when a row exists", arguments: [0, 1, 2])
    func blindCaller(index: Int) {
        let caps = [F.recipient, F.blindContributor, F.viewer][index]
        let s = stats(rows: [row("r-1", budget: 150, spent: 80)])
        #expect(ListDetailBudgetSource.budget(detail: detail(caps: caps), stats: s) == nil)
    }

    @Test("Stats of another year are not used")
    func wrongYear() {
        let s = stats(year: 2025, rows: [row("r-1", budget: 150, spent: 80)])
        #expect(ListDetailBudgetSource.budget(detail: detail(year: 2026), stats: s) == nil)
    }

    @Test("An older list year reads its own year's row")
    func olderYear() {
        let s = stats(year: 2025, rows: [row("r-1", budget: 150, spent: 80)])
        let result = ListDetailBudgetSource.budget(detail: detail(year: 2025), stats: s)
        #expect(result == ListDetailBudget(limit: 150, spent: 80))
    }

    @Test("The recipient id is matched, not the owner or the name")
    func matchesRecipientId() {
        let rows = [
            StatsRecipientBudget(recipientId: "owner-1", displayName: "Ann", budget: 10, spent: 1, remaining: 9)
        ]
        #expect(ListDetailBudgetSource.budget(detail: detail(), stats: stats(rows: rows)) == nil)
    }
}
