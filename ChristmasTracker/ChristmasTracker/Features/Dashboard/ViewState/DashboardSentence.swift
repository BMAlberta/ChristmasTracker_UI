//
//  DashboardSentence.swift
//  ChristmasTracker
//
//  DSH-2 / spec 3.3: the header state sentence. Pure: lists and stats in, words out. First matching
//  rule wins, in the order of the spec table (4 and 4b before 5; 5 before 6, 7 and 8). The sentence is
//  about the caller's own purchases and budget; open items and the caller's own list never feed it.
//

import Foundation

nonisolated enum DashboardTone: Equatable, Sendable {
    case none, warn, alert
}

nonisolated struct DashboardSentence: Equatable, Sendable {
    /// Plain words (ordinary spaces): VoiceOver and the text contract.
    let headline: String
    let supporting: String
    /// The same words as drawn: money pairs are joined with non-breaking spaces (DSH1b-S2).
    let displayHeadline: String
    let displaySupporting: String
    let tone: DashboardTone
    /// "Near limit" or "Over budget" for the warn and alert tones.
    let chipText: String?

    /// `headline` and `supporting` may hold non-breaking spaces; the plain fields are the same words with
    /// ordinary spaces.
    init(headline: String, supporting: String, tone: DashboardTone, chipText: String?) {
        self.headline = NonBreakingText.spoken(headline)
        self.supporting = NonBreakingText.spoken(supporting)
        self.displayHeadline = headline
        self.displaySupporting = supporting
        self.tone = tone
        self.chipText = chipText
    }

    /// The icon follows the tone: gift for no tone, warning, alert. The calm check is for the calm tone only,
    /// which the Dashboard does not have.
    var iconName: String {
        switch tone {
        case .none: return AppIcons.gift
        case .warn: return AppIcons.warning
        case .alert: return AppIcons.alert
        }
    }

    // MARK: - Greeting

    static func greeting(firstName: String?) -> String {
        let trimmed = firstName?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return trimmed.isEmpty ? "Hi" : "Hi, \(trimmed)"
    }

    // MARK: - Rules

    static func make(lists: [GiftList], stats: StatsYear?, currencyCode: String, locale: Locale) -> DashboardSentence {
        func money(_ value: Decimal) -> String {
            MoneyText.currency(value, code: currencyCode, locale: locale)
        }
        let nb = NonBreakingText.space
        func plain(_ headline: String, _ supporting: String) -> DashboardSentence {
            DashboardSentence(headline: headline, supporting: supporting, tone: .none, chipText: nil)
        }

        // Rule 1: no lists at all, of any status.
        if lists.isEmpty {
            return plain(
                "Let's start your first list",
                "Make a list for someone you're shopping for, or a wish list of your own."
            )
        }
        let active = lists.filter { $0.status != .archived }
        // Rule 3c: only archived lists.
        if active.isEmpty {
            return plain("Nothing active right now", "Archived lists are linked below. Start a new list any time.")
        }

        let own = active.filter { $0.relation == .own }
        let hasBuyable = active.contains { $0.relation == .buyable }

        if !hasBuyable {
            if !own.isEmpty {
                // Rule 2 when none of the caller's own lists is shared, otherwise rule 3.
                if own.allSatisfy({ $0.memberCount <= 0 }) {
                    return plain("Invite family to your list", "Share it so they can start shopping. Add more items any time.")
                }
                return plain("Your list is ready", "Add more items any time.")
            }
            // Rule 3b: nothing to buy on, no list of your own; the lists left are followed or co-owned.
            return plain("Nothing to shop for yet", "Lists you follow are below.")
        }

        let budget = stats?.budget

        // Rule 4: a person's limit is exceeded; name the one who is over by the most (first wins a tie).
        if let budget {
            var worst: (person: StatsRecipientBudget, over: Decimal)?
            for person in budget.recipients where person.budget > 0 && person.spent > person.budget {
                let over = person.spent - person.budget
                if worst == nil || over > (worst?.over ?? 0) { worst = (person, over) }
            }
            if let worst {
                return DashboardSentence(
                    headline: "You're \(money(worst.over))\(nb)over budget for \(worst.person.displayName)",
                    supporting: "\(worst.person.displayName)'s limit is \(money(worst.person.budget)) and you've spent \(money(worst.person.spent)).",
                    tone: .alert,
                    chipText: "Over budget"
                )
            }
            // Rule 4b: the total budget is exceeded.
            if budget.totalBudget > 0, budget.totalSpent > budget.totalBudget {
                return DashboardSentence(
                    headline: "You're \(money(budget.totalSpent - budget.totalBudget))\(nb)over your budget",
                    supporting: "You've spent \(money(budget.totalSpent))\(nb)of\(nb)\(money(budget.totalBudget)).",
                    tone: .alert,
                    chipText: "Over budget"
                )
            }
        }

        // Rule 5: nothing bought yet (also when there are no stats).
        guard let stats, stats.itemsPurchased > 0 else {
            return plain("You haven't bought anything yet", "Open a list when you're ready to shop.")
        }

        if let budget, budget.totalBudget > 0 {
            // Rule 6: 90 percent or more used. The percentage rounds down; "left" is the server's remaining.
            if budget.totalSpent * 10 >= budget.totalBudget * 9 {
                return DashboardSentence(
                    headline: "You've used \(percentUsed(spent: budget.totalSpent, total: budget.totalBudget))% of your budget",
                    supporting: "\(money(budget.remaining))\(nb)left.",
                    tone: .warn,
                    chipText: "Near limit"
                )
            }
            // Rule 7: a budget is set.
            return plain(
                "\(money(budget.remaining))\(nb)left in your budget",
                "You've spent \(money(budget.totalSpent))\(nb)of\(nb)\(money(budget.totalBudget))."
            )
        }

        // Rule 8: no budget (a budget of 0 counts as none).
        let gifts = stats.itemsPurchased == 1 ? "1 gift" : "\(stats.itemsPurchased) gifts"
        return plain("You've spent \(money(stats.totalSpent)) on \(gifts)", "Set a budget in Stats to keep track.")
    }

    /// Whole percent of the budget used, rounded down, in Decimal.
    private static func percentUsed(spent: Decimal, total: Decimal) -> Int {
        var raw = spent * 100 / total
        var rounded = Decimal()
        NSDecimalRound(&rounded, &raw, 0, .down)
        return NSDecimalNumber(decimal: rounded).intValue
    }
}
