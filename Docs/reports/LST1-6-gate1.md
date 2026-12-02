# LST1-6 Gate 1 addendum: List detail screen rewrite (split into 6a, 6b, 6c)

Parent: `Docs/reports/LST1-gate1.md`. Full pipeline (capability-flag-driven UI; blind-view privacy). Spec 02 sections 3, 4, 5, 7, 10, 13 and 14. Built on LST1-1 to 1-5d: `ListItem.quantityPurchasedByMe`, `ListDetailActions`, `ListDetailItems`, `ListDetailSentence`, `ListDetailStatCells`, `HeaderBackground`, `HeaderSentenceView`, `ItemStatePill`, `PriorityLabel`, `ListGroupHeader`, `ListItemViewSwitch`, `ListDetailSkeleton`, `GalleryLayout`, `ToastView`. The app must work at every commit: the menu button and the Buy button keep today's behaviours (existing handlers, existing record-purchase sheet) until LST1-7 and LST1-8 replace them. Each part is its own commit with a report.

## 6a: screen content model (pure) and per-list budget source

New pure, nonisolated, Sendable, Equatable composition type (file `Features/Lists/ViewState/ListDetailScreenContent.swift`):

```swift
nonisolated struct ListDetailScreenContent: Equatable, Sendable {
    init(detail: ListDetail, items: [ListItem], budget: ListDetailBudget?, currentUserID: String?,
         currentYear: Int, currencyCode: String, locale: Locale)
    let viewKind: ListDetailViewKind
    let actions: ListDetailActions
    let title: String                    // detail.name
    let avatarInitial: String            // first letter of the recipient's name, uppercased; "" never (fallback "?")
    let avatarIsOwnList: Bool            // recipient view: brand green avatar
    let metaLine: ListDetailMetaLine     // plain + display strings (see below)
    let themeLine: String?               // detail.theme when non-empty (D12)
    let sentence: ListDetailSentence     // LST1-4
    let statCells: [ListDetailStatCell]  // LST1-4
    let groups: [ListDetailGroup]        // LST1-3
    let rowDescriptions: [String: ListDetailRowDescription]   // by item id
    let empty: ListDetailEmptyState?     // nil when there are visible items
    let showsStaleBannerSpace: Bool      // false; the banner stays a view concern (reuse existing load policy)
}

nonisolated struct ListDetailMetaLine: Equatable, Sendable { let plain: String; let display: String }

nonisolated struct ListDetailRowDescription: Equatable, Sendable {
    let metaLine: String            // "High · $45.00 · Qty 2" (priority word, price if any, "Qty n" only when n > 1)
    let accessibilityLabel: String  // spec 10: "NAME. PRIORITY priority. PRICE." then for sighted: "Surprise." when offList, then state words
}

nonisolated struct ListDetailEmptyState: Equatable, Sendable {
    let title: String, message: String
    let buttonTitle: String?        // nil when no add action
    let usesGiftTile: Bool          // own list (recipient)
}
```

Rules:
- Meta line (spec 4.2): `.recipient` kind: "Your list · Shared with N" (N = `detail.memberCount`, singular "Shared with 1"), or "Your list · Not shared yet" when 0. Everyone else: "For NAME · YEAR · VISIBILITY · N members" ("1 member"), visibility words Private, Invite only, Friends only, Public. When `ListDetailMeta.isCoOwner(list:currentUserID:)` the visibility and member count are replaced by "Owned by OWNER": "For NAME · YEAR · Owned by OWNER". Money none. Display variant may use non-breaking spaces between the number and its unit.
- Empty state (spec 7): sighted or blind-contributor with plus available: "No items yet" / "Add the first item to NAME's list." / button "Add the first item" (`.addSurprise`: "Add a surprise gift"); recipient: "No items yet" / "Add things you'd like to receive." with button "Add the first item", `usesGiftTile` true; no plus (archived, viewer, no `canCreateItem`): "Nothing here yet" / "Items will show up here when someone adds them." with no button. A blind view never mentions purchases or surprises.
- Row description: priority word from `ListItemPriority`; price is `expectedUnitPrice` as money (omitted when nil); "Qty n" only when `quantityRequested > 1`. Accessibility label: "NAME. High priority. $45.00." then, for the sighted kind only, "Surprise." for off-list items, then exactly one of "Available", "n of m bought", "Bought by you", "Already bought", "Wrapped", "Gifted". Blind kinds never get state words, "Surprise", counts or any hint.
- Everything else is delegated to the LST1-2 to 1-4 types; the budget is passed in, never computed here.
- `ListDetail` must bridge to the `GiftList` those types take (`ListDetail` has the same fields; add a small, tested conversion if none exists).

Budget source (same story, service layer, `@Instrumented` rules apply): a function that, for a list, returns `ListDetailBudget?`: from `StatsService` data for `detail.year` and the budget row whose `recipientId` equals `detail.recipient.id` (`limit` = that row's budget when > 0, `spent` = its spent); nil when stats are unavailable, the caller is blind (`!canSeeGiftActivity`), or no row exists for the recipient. Reuse `StatsService.load(year:)`; no new endpoint, no new API model. Current-year rules stay inside `ListDetailSentence` and `ListDetailStatCells`.

Tests (written first): every rule above with exact strings; all four view kinds; the co-owner meta line; blind kinds never produce state words, counts or "Surprise"; row descriptions for every item state; empty states for every kind and the archived case; budget source for matching row, no row, blind caller, stats unavailable.

## 6b: header and item views

Views (tokens only, previews at light/dark/accessibility5): `ListDetailHeaderView` (back, menu and plus circle buttons 44pt with accessibility labels "Back to Lists", "List actions", "Add item" / "Add a surprise gift"; avatar tile; title; meta line; optional theme line; divider; chip; `HeaderSentenceView`; stat cells in an adaptive layout: three in a row when they fit, otherwise wrapped to rows and one column at accessibility sizes, mirroring the Dashboard header's `column` layout; BY YOU cell uses the BOUGHT colour), the stale banner reuse, `ListDetailItemRowView` for Detailed and Compact (thumbnail tile with the gift icon, name, `PriorityLabel`, price and "Qty n", pill; Compact puts the pill on the meta line; one button to Item detail; trailing circular Buy button replaces the chevron when `showsBuy`; dimmed name only for Already bought, no strikethrough), `ListDetailGalleryCardView` (two columns, one at accessibility sizes), group sections with `ListGroupHeader` (the item-view switch on the first header), empty-state card, and an `ListDetailBody` that assembles them from `ListDetailScreenContent`. No behaviour wiring yet: closures for tap, Buy, plus, menu and back are parameters.

Identifiers per spec 13: `list.header`, `list.back`, `list.menu`, `list.add`, `list.title`, `list.meta`, `list.chip`, `list.sentence`, `list.stat.bought|byYou|spent`, `list.itemView.*`, `list.group.*`, `list.item.<id>`, `list.item.<id>.pill`, `list.item.<id>.buy`, `list.empty`, `list.empty.add`; the scroll root keeps `listDetail.root` (D13). Accessibility per spec 10: the header sentence is one element; each item row is one element with the label from the content model; the Buy button is its own element "Record purchase of NAME"; group headers are headings; targets at least 44pt, rows at least 64pt; no state colour-only. Blind kinds render no pill, cell, count or Buy button, and no empty slot hints that anything is hidden.

The existing component gallery pack (LST1-5d) is extended or a list-detail screenshot pack is added at the end of 6c.

## 6c: wiring, state and replacement of the old screen

Rewrite `ListDetailView` to use `ListDetailBody`: loading skeleton, full error (existing policy), stale banner with Retry and "Updated just now", pull to refresh with scroll position kept, item-view store from the environment (injected in `ChristmasTrackerApp`), navigation to Item detail and Add item, the existing edit, members, archive, leave and record-purchase flows reached from the menu and Buy buttons through the existing handlers (LST1-7 and LST1-8 replace the sheets), `ToastPresenter` ready for LST1-8. Remove the old header cards, counts, badges and item section, and migrate the tests and UI tests that pinned them (the audit lists them: scan tests on `ListDetailView`, `ButtonChromeScanTests`, `RecordPurchaseViewScanTests`, the `ItemStatusIdentifierUITests` identifiers, page objects and `UITestIdentifiers`); every edited existing test is listed in the report with the reason. The Dashboard's list cards lead here and must still work.

## Process

6a: full pipeline (test-writer, then implementer, then convention-reviewer and acceptance-reviewer). 6b and 6c: implementer with isolated test-writer for the pure parts; UI parts are checked by screenshots (extend the pack, export to new empty folders, acceptance-reviewer looks at them, including accessibility5 and the blind views). Use `scripts/verify.sh` before each commit; remember its framework scan only reads committed lines.
