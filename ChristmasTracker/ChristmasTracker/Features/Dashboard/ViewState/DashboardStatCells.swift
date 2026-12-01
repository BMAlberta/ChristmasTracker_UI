//
//  DashboardStatCells.swift
//  ChristmasTracker
//
//  DSH-2 / spec 3.4: the three header stat cells as StatCellState. Labels are stored in sentence
//  case; the view shows them in capitals.
//

import Foundation

nonisolated struct DashboardStatCells: Equatable, Sendable {
    let bought: StatCellState
    let spent: StatCellState
    let budget: StatCellState

    static func make(stats: StatsYear?, currencyCode: String, locale: Locale) -> DashboardStatCells {
        func money(_ value: Decimal) -> String {
            MoneyText.currency(value, code: currencyCode, locale: locale)
        }
        let items = stats?.itemsPurchased ?? 0
        let spentTotal = stats?.totalSpent ?? 0

        let bought = StatCellState(
            label: "Bought", value: "\(items)", subLine: items == 1 ? "gift" : "gifts",
            metric: .bought, tone: .normal
        )
        let spent = StatCellState.amount(
            label: "Spent", amount: spentTotal, currencyCode: currencyCode, locale: locale,
            subLine: "this year", metric: .spent, tone: .normal
        )

        let budget: StatCellState
        if let plan = stats?.budget, plan.totalBudget > 0 {
            if plan.totalSpent > plan.totalBudget {
                budget = StatCellState(
                    label: "Budget", value: "-\(money(plan.totalSpent - plan.totalBudget))",
                    subLine: NonBreakingText.joined("over", money(plan.totalBudget)), metric: .budget, tone: .alert
                )
            } else {
                budget = StatCellState(
                    label: "Budget left", value: money(plan.remaining),
                    subLine: NonBreakingText.joined("of", money(plan.totalBudget)), metric: .budget,
                    tone: plan.totalSpent * 10 >= plan.totalBudget * 9 ? .warn : .normal
                )
            }
        } else {
            budget = StatCellState(label: "Budget", value: "None", subLine: "Not set", metric: .budget, tone: .normal)
        }
        return DashboardStatCells(bought: bought, spent: spent, budget: budget)
    }
}
