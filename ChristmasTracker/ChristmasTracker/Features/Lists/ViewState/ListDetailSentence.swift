//
//  ListDetailSentence.swift
//  ChristmasTracker
//
//  LST1-4 / spec 02 section 4.3: the list detail header sentence and chip. Pure: list, flags, items and
//  the per-person budget in, words out. First matching rule wins. Blind kinds never see counts, money
//  or status words. Rules 6 and 9 use the per-person limit and spend only, current-year lists only,
//  never archived (D2, D7).
//

import Foundation

nonisolated enum ListDetailTone: Equatable, Sendable {
    case none, calm, warn, alert, neutral
}

nonisolated struct ListDetailChip: Equatable, Sendable {
    let text: String
    let tone: ListDetailTone
}

/// Spend and limit for this list's recipient and year. A nil limit or one at or below zero means no limit.
nonisolated struct ListDetailBudget: Equatable, Sendable {
    let limit: Decimal?
    let spent: Decimal

    /// The limit when one is set.
    var activeLimit: Decimal? {
        guard let limit, limit > 0 else { return nil }
        return limit
    }
}

nonisolated struct ListDetailSentence: Equatable, Sendable {
    /// Plain words (ordinary spaces): VoiceOver and the text contract.
    let headline: String
    let supporting: String
    /// The same words as drawn: money pairs are joined with non-breaking spaces.
    let displayHeadline: String
    let displaySupporting: String
    let tone: ListDetailTone
    let chip: ListDetailChip?
    /// 1...10 for the numbered rules, 0 for the blind-contributor copy.
    let rule: Int

    /// `headline` and `supporting` may hold non-breaking spaces; the plain fields are the same words with
    /// ordinary spaces.
    init(headline: String, supporting: String, tone: ListDetailTone, chip: ListDetailChip?, rule: Int) {
        self.headline = NonBreakingText.spoken(headline)
        self.supporting = NonBreakingText.spoken(supporting)
        self.displayHeadline = headline
        self.displaySupporting = supporting
        self.tone = tone
        self.chip = chip
        self.rule = rule
    }

    private static let archivedChip = ListDetailChip(text: "Archived", tone: .neutral)

    static func make(
        list: GiftList, actions: ListDetailActions, items: ListDetailItems,
        budget: ListDetailBudget?, currentYear: Int, currencyCode: String, locale: Locale
    ) -> ListDetailSentence {
        let base = rules(
            list: list, actions: actions, items: items, budget: budget,
            currentYear: currentYear, currencyCode: currencyCode, locale: locale
        )
        guard actions.isArchived, base.chip == nil else { return base }
        return ListDetailSentence(
            headline: base.displayHeadline, supporting: base.displaySupporting,
            tone: base.tone, chip: archivedChip, rule: base.rule
        )
    }

    // MARK: - Rules

    private static func rules(
        list: GiftList, actions: ListDetailActions, items: ListDetailItems,
        budget: ListDetailBudget?, currentYear: Int, currencyCode: String, locale: Locale
    ) -> ListDetailSentence {
        func money(_ value: Decimal) -> String {
            MoneyText.currency(value, code: currencyCode, locale: locale)
        }
        let nb = NonBreakingText.space
        let name = list.recipient.displayName
        func plain(_ headline: String, _ supporting: String, rule: Int) -> ListDetailSentence {
            ListDetailSentence(headline: headline, supporting: supporting, tone: .none, chip: nil, rule: rule)
        }
        func emptySentence() -> ListDetailSentence {
            if actions.plus != nil {
                return plain("No items yet", "Add the first item to get started.", rule: 4)
            }
            return plain("No items yet", "Nothing has been added yet.", rule: 5)
        }

        switch actions.viewKind {
        case .recipient:
            if items.isEmpty {
                return plain("Start your list", "Add things you'd like to receive.", rule: 2)
            }
            return plain("Add anything you'd like", "Edit it any time.", rule: 1)
        case .viewer:
            return plain("You're following this list", "Take a look at what's on it.", rule: 3)
        case .blindContributor:
            if items.isEmpty { return emptySentence() }
            return plain("Add items to \(name)'s list", "Manage this list.", rule: 0)
        case .sighted:
            break
        }

        if items.isEmpty { return emptySentence() }

        let active = !actions.isArchived && list.year == currentYear
        let limit = active ? budget?.activeLimit : nil
        let spent = budget?.spent ?? 0

        // Rule 6: over the per-person limit.
        if let limit, spent > limit {
            return ListDetailSentence(
                headline: "You're \(money(spent - limit))\(nb)over budget for \(name)",
                supporting: "The limit is \(money(limit)) and you've spent \(money(spent)).",
                tone: .alert, chip: ListDetailChip(text: "Over budget", tone: .alert), rule: 6
            )
        }
        // Rule 7: archived.
        if actions.isArchived {
            return ListDetailSentence(
                headline: "This list is archived",
                supporting: "It's read-only now. You can still look through it.",
                tone: .neutral, chip: nil, rule: 7
            )
        }
        let counts = items.counts
        // Rule 8: everything bought.
        if let counts, counts.open == 0, counts.total > 0 {
            return ListDetailSentence(
                headline: "Everything's bought",
                supporting: counts.total == 1
                    ? "The only item on \(name)'s list is covered."
                    : "All \(counts.total) items on \(name)'s list are covered.",
                tone: .calm, chip: ListDetailChip(text: "All bought", tone: .calm), rule: 8
            )
        }
        // Rule 9: 90 percent or more used, not over.
        if let limit, spent * 10 >= limit * 9 {
            return ListDetailSentence(
                headline: "You've used \(percentUsed(spent: spent, limit: limit))% of \(name)'s budget",
                supporting: "\(money(limit - spent))\(nb)left.",
                tone: .warn, chip: ListDetailChip(text: "Near limit", tone: .warn), rule: 9
            )
        }
        // Rule 10: open items.
        let open = counts?.open ?? 0
        let headline = open == 1 ? "1 item still open" : "\(open) items still open"
        let supporting = counts?.topOpen.map { "Highest priority: \($0.name)" } ?? ""
        return plain(headline, supporting, rule: 10)
    }

    /// Whole percent of the limit used, rounded down, in Decimal.
    private static func percentUsed(spent: Decimal, limit: Decimal) -> Int {
        var raw = spent * 100 / limit
        var rounded = Decimal()
        NSDecimalRound(&rounded, &raw, 0, .down)
        return NSDecimalNumber(decimal: rounded).intValue
    }
}
