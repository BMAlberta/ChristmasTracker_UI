//
//  ListDetailBudgetSource.swift
//  ChristmasTracker
//
//  LST1-6a: the per-list budget from the year's statistics. Pure; the async caller awaits
//  StatsService.load(year:) and passes the result in. Blind callers never get a budget.
//

import Foundation

nonisolated enum ListDetailBudgetSource {
    static func budget(detail: ListDetail, stats: StatsYear?) -> ListDetailBudget? {
        guard let stats, stats.year == detail.year, ListDetailViewKind(detail.capabilities) == .sighted,
              let block = stats.budget,
              let row = block.recipients.first(where: { $0.recipientId == detail.recipient.id })
        else { return nil }
        return ListDetailBudget(limit: row.budget > 0 ? row.budget : nil, spent: row.spent)
    }
}
