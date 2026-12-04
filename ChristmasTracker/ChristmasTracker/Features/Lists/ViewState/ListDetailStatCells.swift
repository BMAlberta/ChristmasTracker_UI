//
//  ListDetailStatCells.swift
//  ChristmasTracker
//
//  LST1-4 / spec 02 section 4.4: the BOUGHT, BY YOU and SPENT cells for the sighted view. Pure.
//  Archived and older-year lists never warn or alert and never show the limit (D2, LST-9, LST-24).
//

import Foundation

nonisolated struct ListDetailStatCell: Equatable, Sendable {
    enum Kind: Equatable, Sendable { case bought, byYou, spent }

    let kind: Kind
    /// "BOUGHT", "BY YOU", "SPENT" or "OVER BY".
    let label: String
    /// Plain value; the display variant joins money pairs with non-breaking spaces.
    let value: String
    let displayValue: String
    let sub: String
    let displaySub: String
    let tone: ListDetailTone
    let accessibilityLabel: String
}

nonisolated struct ListDetailStatCells: Equatable, Sendable {
    /// Empty unless the view is sighted and has items.
    static func make(
        list: GiftList, actions: ListDetailActions, items: ListDetailItems,
        budget: ListDetailBudget?, currentYear: Int, currencyCode: String, locale: Locale
    ) -> [ListDetailStatCell] {
        guard actions.viewKind == .sighted, !items.isEmpty, let counts = items.counts else { return [] }
        func money(_ value: Decimal) -> String {
            MoneyText.currency(value, code: currencyCode, locale: locale)
        }

        let bought = cell(
            kind: .bought, label: "BOUGHT", value: "\(counts.bought)", sub: "of \(counts.total)",
            tone: .none, spoken: "Bought, \(counts.bought) of \(counts.total)"
        )
        let unit = counts.boughtByYou == 1 ? "item" : "items"
        let byYou = cell(
            kind: .byYou, label: "BY YOU", value: "\(counts.boughtByYou)", sub: unit,
            tone: .none, spoken: "By you, \(counts.boughtByYou) \(unit)"
        )
        return [bought, byYou, spentCell(list: list, actions: actions, budget: budget, currentYear: currentYear, money: money)]
    }

    private static func spentCell(
        list: GiftList, actions: ListDetailActions, budget: ListDetailBudget?,
        currentYear: Int, money: (Decimal) -> String
    ) -> ListDetailStatCell {
        let nb = NonBreakingText.space
        guard let budget else {
            return cell(
                kind: .spent, label: "SPENT", value: "\u{2014}", sub: "on this list",
                tone: .none, spoken: "Spent, not available"
            )
        }
        let limit = (!actions.isArchived && list.year == currentYear) ? budget.activeLimit : nil
        guard let limit else {
            return cell(
                kind: .spent, label: "SPENT", value: money(budget.spent), sub: "on this list",
                tone: .none, spoken: "Spent, \(money(budget.spent)) on this list"
            )
        }
        if budget.spent > limit {
            let over = money(budget.spent - limit)
            return cell(
                kind: .spent, label: "OVER BY", value: over, sub: "limit \(money(limit))",
                displaySub: "limit\(nb)\(money(limit))",
                tone: .alert, spoken: "Over by, \(over), limit \(money(limit))"
            )
        }
        let warn = budget.spent * 10 >= limit * 9
        return cell(
            kind: .spent, label: "SPENT", value: money(budget.spent), sub: "of \(money(limit))",
            displaySub: "of\(nb)\(money(limit))",
            tone: warn ? .warn : .none, spoken: "Spent, \(money(budget.spent)) of \(money(limit))"
        )
    }

    private static func cell(
        kind: ListDetailStatCell.Kind, label: String, value: String, sub: String,
        displaySub: String? = nil, tone: ListDetailTone, spoken: String
    ) -> ListDetailStatCell {
        ListDetailStatCell(
            kind: kind, label: label, value: value, displayValue: value, sub: sub,
            displaySub: displaySub ?? sub, tone: tone, accessibilityLabel: spoken
        )
    }
}
