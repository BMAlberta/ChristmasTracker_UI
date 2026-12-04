# LST1-4 Gate 1 addendum: header sentence, chip and stat cells

Parent: `Docs/reports/LST1-gate1.md` (D2, D3, D4, D5, D7). Solo path. Spec 02 sections 4.3 and 4.4. Pure view-state, no UI, no icons or colours (LST1-5 adds tokens and icons). Mirror `DashboardSentence` and `DashboardStatCells` (Features/Dashboard/ViewState): plain strings for VoiceOver plus display strings with non-breaking spaces via `NonBreakingText`, money via `MoneyText.currency(value, code:, locale:)`.

## Interface (new, `Features/Lists/ViewState/ListDetailSentence.swift` and `ListDetailStatCells.swift`)

```swift
nonisolated enum ListDetailTone: Equatable, Sendable { case none, calm, warn, alert, neutral }

nonisolated struct ListDetailChip: Equatable, Sendable { let text: String; let tone: ListDetailTone }

/// Spend and limit for this list's recipient and year (from the stats budget row). nil = not known.
nonisolated struct ListDetailBudget: Equatable, Sendable {
    let limit: Decimal?   // nil or <= 0 means no limit
    let spent: Decimal
}

nonisolated struct ListDetailSentence: Equatable, Sendable {
    let headline: String, supporting: String            // plain, ordinary spaces
    let displayHeadline: String, displaySupporting: String   // money pairs joined with non-breaking spaces
    let tone: ListDetailTone                             // .none for no-tone sentences
    let chip: ListDetailChip?
    let rule: Int                                        // 1...10 for sighted/recipient/viewer rules, 0 for the blind-contributor copy (D3)
    static func make(
        list: GiftList, actions: ListDetailActions, items: ListDetailItems,
        budget: ListDetailBudget?, currentYear: Int, currencyCode: String, locale: Locale
    ) -> ListDetailSentence
}

nonisolated struct ListDetailStatCell: Equatable, Sendable {
    enum Kind: Equatable, Sendable { case bought, byYou, spent }
    let kind: Kind
    let label: String         // "BOUGHT", "BY YOU", "SPENT", or "OVER BY"
    let value: String         // plain; display variant has non-breaking spaces where money pairs occur
    let displayValue: String
    let sub: String           // "of N", "item"/"items", "of $L", "on this list", "limit $L"
    let displaySub: String
    let tone: ListDetailTone  // .none, .warn, .alert
    let accessibilityLabel: String
}

nonisolated struct ListDetailStatCells: Equatable, Sendable {
    static func make(
        list: GiftList, actions: ListDetailActions, items: ListDetailItems,
        budget: ListDetailBudget?, currentYear: Int, currencyCode: String, locale: Locale
    ) -> [ListDetailStatCell]    // [] when not shown
}
```

`NAME` is `list.recipient.displayName`. "Current-year list" means `list.year == currentYear`. `items.counts` is nil for blind kinds. Rules are first match wins.

## Sentence rules (spec 4.3, with decisions)

Evaluate by `actions.viewKind`:

1. `.recipient`: items empty is rule 2 "Start your list" / "Add things you'd like to receive."; else rule 1 "Add anything you'd like" / "Edit it any time." Tone none.
2. `.viewer`: rule 3 "You're following this list" / "Take a look at what's on it." (even when empty or archived).
3. `.blindContributor` (D3): items empty is rule 4/5 below; else rule 0 headline "Add items to NAME's list", supporting "Manage this list.", tone none.
4. `.sighted`, in order: empty items with `actions.plus != nil` is rule 4 "No items yet" / "Add the first item to get started."; empty otherwise is rule 5 "No items yet" / "Nothing has been added yet."; rule 6 (current-year list, not archived, limit > 0, spent > limit): alert, chip "Over budget", headline "You're $X over budget for NAME" (X = spent - limit), supporting "The limit is $L and you've spent $S."; rule 7 (archived): neutral, headline "This list is archived", supporting "It's read-only now. You can still look through it."; rule 8 (open count 0, total > 0): calm, chip "All bought", headline "Everything's bought", supporting "All N items on NAME's list are covered." (N = counts.total); rule 9 (current-year, not archived, limit > 0, spent*10 >= limit*9, not over): warn, chip "Near limit", headline "You've used N% of NAME's budget" (N rounded down, Decimal arithmetic), supporting "$X left." (X = limit - spent); rule 10: headline "N items still open" ("1 item still open" for one), supporting "Highest priority: ITEM NAME" (counts.topOpen name), tone none.
5. Chip: every archived list carries the neutral chip "Archived" (D2), whatever rule matched; no rule 6, 8 or 9 chip ever appears on an archived list. Rules 6 and 9 use only the per-person limit and spend (D7), never the total budget. A nil budget or limit means rules 6 and 9 are skipped.
6. Money pairs ("$X over budget", "$X left", "$S of $L") never split across lines in the display strings (non-breaking spaces), plain strings use ordinary spaces.

## Stat cells (spec 4.4)

Returned only for `.sighted` when items are non-empty; otherwise `[]`. Three cells in order:
- BOUGHT: value `counts.bought` (surprises included, D4), sub "of N" (`counts.total`), tone none.
- BY YOU: value `counts.boughtByYou`, sub "item" for 1 else "items", tone none.
- SPENT: value money of `budget.spent` (value "—" and spoken "not available" when `budget` is nil), sub "of $L" when a limit exists and `list.year == currentYear`, otherwise "on this list". Not archived and current-year: spent > limit becomes label "OVER BY", value the overage, sub "limit $L", tone alert; spent*10 >= limit*9 (not over) keeps label SPENT, tone warn. Archived or older-year lists never get warn or alert (LST-9, LST-24).
- Each cell has an `accessibilityLabel` that reads label, value and sub in plain words (for example "Spent, $120.00 of $200.00").

## Tests (write first)

Every rule 0 to 10 with an exact-string test; first-match ordering (rule 6 beats 8 and 9; 7 beats 8 and 9; 4/5 beat 6); archived never shows 6, 8, 9 and always carries the "Archived" chip for every view kind; older-year list ignores the limit; singular "1 item still open"; 90 percent boundary (89.9 percent not, exactly 90 percent yes, rounded-down percent); limit 0 or nil skips rules 6 and 9; nil budget; blind kinds never contain any count, money or status word in headline, supporting or chip; stat cells shown only for sighted with items; OVER BY and warn states; non-breaking spaces in display strings but not in plain ones; Decimal money with two places.

## Scope

New `Features/Lists/ViewState/ListDetailSentence.swift`, `ListDetailStatCells.swift` (and a small shared file if needed), tests under `ChristmasTracker/ChristmasTrackerTests/Features/Lists/`. No other production files change. No `myRole`; no icons or colours.
