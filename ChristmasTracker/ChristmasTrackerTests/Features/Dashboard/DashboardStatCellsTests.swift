//
//  DashboardStatCellsTests.swift
//  ChristmasTrackerTests
//
//  DSH-2 / spec 3.4 v2: the three header stat cells (BOUGHT, SPENT, BUDGET LEFT) as StatCellState.
//  Contract: DashboardStatCells.make(stats:currencyCode:locale:) with bought, spent, budget.
//  The label is compared in capitals because StatCellState stores the label as written and the view
//  capitalizes it (see the report: spec gap on label case).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard stat cells Tests")
struct DashboardStatCellsTests {

    typealias F = DashboardFixtures

    private func make(_ stats: StatsYear?) -> DashboardStatCells {
        DashboardStatCells.make(stats: stats, currencyCode: F.usd, locale: F.enUS)
    }

    // MARK: - BOUGHT and SPENT

    @Test("DSH-1 BOUGHT: value is items purchased, sub line follows the plural, normal tone")
    func bought() {
        let many = make(F.stats(items: 12, total: nil, spent: "45.00")).bought
        #expect(many.label.uppercased() == "BOUGHT")
        #expect(many.value == "12")
        #expect(many.subLine == "gifts")
        #expect(many.metric == .bought)
        #expect(many.tone == .normal)

        let one = make(F.stats(items: 1, total: nil, spent: "5.00")).bought
        #expect(one.value == "1")
        #expect(one.subLine == "gift")

        let none = make(F.stats(items: 0, total: nil, spent: "0.00")).bought
        #expect(none.value == "0")
        #expect(none.subLine == "gifts")
    }

    @Test("DSH-1 SPENT: value is total spent with cents, sub line this year, normal tone")
    func spent() {
        let cell = make(F.stats(items: 3, total: nil, spent: "1234.50")).spent
        #expect(cell.label.uppercased() == "SPENT")
        #expect(cell.value == "$1,234.50")
        #expect(cell.subLine == "this year")
        #expect(cell.metric == .spent)
        #expect(cell.tone == .normal)
    }

    @Test("BOUGHT and SPENT stay normal when the budget is over")
    func boughtSpentNormalWhenOver() {
        let cells = make(F.stats(total: "100.00", spent: "150.00"))
        #expect(cells.bought.tone == .normal)
        #expect(cells.spent.tone == .normal)
    }

    // MARK: - BUDGET

    @Test("DSH-1 BUDGET with no budget: BUDGET, None, Not set, normal")
    func budgetNone() {
        let cell = make(F.stats(total: nil, spent: "20.00")).budget
        #expect(cell.label.uppercased() == "BUDGET")
        #expect(cell.value == "None")
        #expect(cell.subLine == "Not set")
        #expect(cell.metric == .budget)
        #expect(cell.tone == .normal)
    }

    @Test("a total budget of 0 reads as no budget")
    func budgetZero() {
        let cell = make(F.stats(total: "0.00", spent: "0.00")).budget
        #expect(cell.label.uppercased() == "BUDGET")
        #expect(cell.value == "None")
        #expect(cell.subLine == "Not set")
        #expect(cell.tone == .normal)
    }

    @Test("DSH-1 BUDGET LEFT: remaining and of total, normal below 90 percent")
    func budgetLeft() {
        let cell = make(F.stats(total: "1000.00", spent: "250.25")).budget
        #expect(cell.label.uppercased() == "BUDGET LEFT")
        #expect(cell.value == "$749.75")
        #expect(cell.subLine == "of $1,000.00")
        #expect(cell.metric == .budget)
        #expect(cell.tone == .normal)
    }

    @Test("just under 90 percent stays normal")
    func justUnderNinety() {
        let cell = make(F.stats(total: "1000.00", spent: "899.99")).budget
        #expect(cell.tone == .normal)
        #expect(cell.value == "$100.01")
    }

    @Test("DSH-3 near: exactly 90 percent takes the warn tone with the same texts")
    func budgetWarn() {
        let cell = make(F.stats(total: "1000.00", spent: "900.00")).budget
        #expect(cell.label.uppercased() == "BUDGET LEFT")
        #expect(cell.value == "$100.00")
        #expect(cell.subLine == "of $1,000.00")
        #expect(cell.tone == .warn)
    }

    @Test("exactly 100 percent used is warn, not alert")
    func budgetFull() {
        let cell = make(F.stats(total: "1000.00", spent: "1000.00")).budget
        #expect(cell.label.uppercased() == "BUDGET LEFT")
        #expect(cell.value == "$0.00")
        #expect(cell.tone == .warn)
    }

    @Test("DSH-4 over: label BUDGET, value -$X, sub over $T, alert tone")
    func budgetOver() {
        let cell = make(F.stats(total: "1000.00", spent: "1050.25")).budget
        #expect(cell.label.uppercased() == "BUDGET")
        #expect(cell.value == "-$50.25")
        #expect(cell.subLine == "over $1,000.00")
        #expect(cell.metric == .budget)
        #expect(cell.tone == .alert)
    }

    @Test("over by one cent is alert")
    func budgetOverByACent() {
        let cell = make(F.stats(total: "1000.00", spent: "1000.01")).budget
        #expect(cell.value == "-$0.01")
        #expect(cell.tone == .alert)
    }

    // MARK: - nil stats and locale

    @Test("nil stats: zero values and no budget")
    func nilStats() {
        let cells = make(nil)
        #expect(cells.bought.value == "0")
        #expect(cells.bought.subLine == "gifts")
        #expect(cells.spent.value == "$0.00")
        #expect(cells.spent.subLine == "this year")
        #expect(cells.budget.value == "None")
        #expect(cells.budget.subLine == "Not set")
        #expect(cells.budget.label.uppercased() == "BUDGET")
        #expect(cells.budget.tone == .normal)
    }

    @Test("money follows the injected currency and locale")
    func localeInjected() {
        let cells = DashboardStatCells.make(
            stats: F.stats(total: "1000.00", spent: "250.25"), currencyCode: "EUR", locale: Locale(identifier: "de_DE")
        )
        #expect(cells.spent.value.contains("250,25"))
        #expect(cells.spent.value.contains("€"))
    }
}
