# LST1-3 Gate 1 addendum: item logic (groups, sort, pills, priority, counts)

Parent: `Docs/reports/LST1-gate1.md` (D4, D8). Solo path (pure value types, no new service interface). One implementer writes failing tests first, then implements, then loops build and test. Spec 02 sections 5.1 to 5.4 and 10.

## Interface (new, `Features/Lists/ViewState/ListDetailItems.swift`; split if over limits)

```swift
nonisolated enum ListItemPriority: Equatable, Sendable {
    case high, medium, low
    init(apiValue: Int)          // 1...3 high, 4...6 medium, 7...10 low (1 is highest); <= 0 high, > 10 low (clamped)
    var word: String             // "High", "Medium", "Low"
    var barCount: Int            // 3, 2, 1
}

nonisolated enum ListItemPill: Equatable, Sendable {
    case partial(bought: Int, of: Int)   // "n of m bought"
    case boughtByYou, alreadyBought, surprise, wrapped, gifted
    var text: String   // "2 of 3 bought", "Bought by you", "Already bought", "Surprise", "Wrapped", "Gifted"
}

nonisolated struct ListDetailItemRow: Equatable, Identifiable, Sendable {
    let item: ListItem
    var id: String { item.id }
    let priority: ListItemPriority
    let pills: [ListItemPill]    // [] for blind kinds; surprise pill first, then the state pill
    let dimsName: Bool           // true only for alreadyBought (no strikethrough)
    let showsBuy: Bool           // actions.showsBuy(itemStatus: item.status)
}

nonisolated enum ListDetailGroupKind: Equatable, Sendable { case open, bought, surprises, flat }

nonisolated struct ListDetailGroup: Equatable, Sendable {
    let kind: ListDetailGroupKind
    let rows: [ListDetailItemRow]
}

nonisolated struct ListDetailItemCounts: Equatable, Sendable {
    let total: Int          // all visible items, surprises included (D4)
    let bought: Int         // purchased, wrapped, gifted, surprises included (D4)
    let open: Int           // total - bought
    let boughtByYou: Int    // bought-state items with quantityPurchasedByMe > 0 (nil counts as 0)
    let topOpen: ListItem?  // highest priority open item (lowest api value), then name; surprises included
}

nonisolated struct ListDetailItems: Equatable, Sendable {
    init(items: [ListItem], capabilities: ListCapabilities, status: ListStatus)
    let groups: [ListDetailGroup]        // empty groups omitted
    let counts: ListDetailItemCounts?    // nil for every blind kind (never leak counts)
    var isEmpty: Bool                    // no visible items
}
```

## Rules

1. Visibility: reuse `ItemPermissions.visibleItems` (hidden off-list items are dropped). Build `ListDetailActions(capabilities:status:)` internally for the view kind and `showsBuy`.
2. Sighted kind: groups in order `.open` (available and partial, not surprise), `.bought` (purchased, wrapped, gifted, not surprise), `.surprises` (every `offList` item, any state). Blind kinds (`.recipient`, `.blindContributor`, `.viewer`): one `.flat` group of all visible items, no pills, `dimsName` false, `showsBuy` false, `counts` nil, and the item's status is never consulted.
3. Sort in every group: priority api value ascending (1 first), then name, case-insensitive, then id for stability.
4. Pills (sighted only): surprise items start with `.surprise`. State pill: available none; partial `.partial(bought: n, of: m)` with n = `quantityPurchased` else `totalQuantityPurchased` else 0, m = `quantityRequested`; purchased `.boughtByYou` when `quantityPurchasedByMe > 0` else `.alreadyBought` (nil = 0); wrapped `.wrapped`; gifted `.gifted`. `dimsName` true only for `.alreadyBought`.
5. Counts per D4. Open count includes open surprises; `boughtByYou` never exceeds `bought`. `topOpen` ignores bought items.
6. Priority map per D8; `word` and `barCount` as above.
7. All types nonisolated Sendable Equatable; no force unwraps; never reads `myRole`; no UI, no networking.

## Tests to write first (red), then green

Each rule above, including: blind kinds never expose status, pills, counts or surprise grouping even if items carry purchased statuses; a hidden off-list item is dropped for a caller without `canSeeOffList`; sort order ties; priority boundaries 0, 1, 3, 4, 6, 7, 10, 11; nil `quantityPurchasedByMe` treated as 0 for a sighted caller; partial fallback chain; empty list.

## Scope

New `Features/Lists/ViewState/ListDetailItems*.swift` and tests under `ChristmasTracker/ChristmasTrackerTests/Features/Lists/`. No other production files change.
