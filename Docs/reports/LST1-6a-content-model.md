# LST1-6a: screen content model and per-list budget source (pure)

Branch `feat/lst1-list-detail`. Full pipeline: test-writer (red), implementer (green), convention-reviewer and acceptance-reviewer (acceptance approved with no rejections; convention found no hard blocks and four warnings, fixed through a second test-writer and implementer round). Interface: `Docs/reports/LST1-6-gate1.md` (6a). Contract CONFORMANT, revision 51. No API models, networking or UI.

## What changed

- New `Features/Lists/ViewState/ListDetailScreenContent.swift`: `ListDetailScreenContent` (view kind, actions, title, avatar initial and own-list flag, meta line, theme line, sentence, stat cells, groups, row descriptions, empty state) and `ListDetailMetaLine` with a `make(list:viewKind:currentUserID:)` helper. Recipient meta line "Your list · Shared with N" or "Your list · Not shared yet"; everyone else "For NAME · YEAR · VISIBILITY · N members" (singular "1 member"); a co-owner sees "Owned by OWNER" in place of visibility and member count; the display variant joins a number to its unit with a non-breaking space. Everything else delegates to LST1-2 to 1-4.
- New `Features/Lists/ViewState/ListDetailRowDescription.swift`: `ListDetailRowDescription` (meta line "High · $45.00 · Qty 2", price omitted when nil, "Qty n" only above 1; accessibility label "NAME. High priority. $45.00." then for the sighted kind "Surprise." and exactly one state phrase) and `ListDetailEmptyState` (sighted or contributor with plus: "No items yet" / "Add the first item to NAME's list." / "Add the first item"; sighted member with surprise plus: "Add a surprise gift"; recipient: "Add things you'd like to receive." with the gift tile; no plus: "Nothing here yet" / "Items will show up here when someone adds them." with no button). Blind kinds never get state words, counts or "Surprise".
- New `Features/Lists/ViewState/ListDetailBudgetSource.swift`: pure `ListDetailBudgetSource.budget(detail:stats:)` returning nil unless the view kind is sighted, stats exist, `stats.year == detail.year`, a budget block exists and a row has `recipientId == detail.recipient.id`; otherwise `ListDetailBudget(limit: row.budget > 0 ? row.budget : nil, spent: row.spent)`. The first row wins for duplicates.
- Tightened `ListDetailActions.plus` (LST1-2 file): `.addSurprise` only for the sighted view kind; blind kinds always get `.addItem`, so a blind view never mentions surprises. `Docs/reports/LST1-2-gate1.md` rule 2 carries a note. This closes the accepted-risk item from the LST1-2 report.
- Tests: `ListDetailScreenContentFixtures.swift`, `ListDetailScreenContentTests.swift`, `ListDetailRowDescriptionTests.swift`, `ListDetailEmptyStateTests.swift`, `ListDetailBudgetSourceTests.swift`; the `ListDetail` to `GiftList` bridge (`asGiftList()`) already existed and was reused.

## Commands and raw output

Red (test-writer): first compile error from `xcrun xcresulttool get build-results`: "Cannot find type 'ListDetailEmptyState' in scope" (`ListDetailEmptyStateTests.swift` line 18).

Red after the review round (test-writer): `scripts/test.sh` ran 6382 tests, 6381 passed and 1 failed: `ListDetailBudgetSourceTests/recipientAllTrue(): Expectation failed: ListDetailBudgetSource.budget(detail: detail(caps: caps), stats: s) == nil → ListDetailBudget(limit: Optional(150), spent: 80)`.

Green (implementer): `scripts/test.sh`: `tests: 6382 passed, 0 failed, 0 skipped`. `scripts/verify.sh`: `=== verify: OK ===` (build 9s, unit tests 100s, ui smoke 28s, 177s total; the prohibited-frameworks step printed nothing).

## Deviations

- Edited existing test: `ListDetailActionsPlusTests` `exhaustivePlus` (the 4096-flag sweep). Its expected value used the old rule (`canAddOffList && !isRecipient`); the first update called `ListDetailViewKind(...)` (not independent, per the convention review) and was restated from raw flags: `.addSurprise` iff `canCreateItem && !archived && canAddOffList && canSeeGiftActivity && !isRecipient`, nil when archived or `!canCreateItem`, else `.addItem`. Two named tests were added for the case the tightening fixes. No other existing test changed.
- The per-list budget source is a pure, synchronous function (the test-writer's proposal), not an `@Instrumented` service function as the Gate 1 text said. The async caller that awaits `StatsService.load(year: detail.year)` is not written yet: it belongs to 6c and must carry `@Instrumented` or manual instrumentation (explanatory comment for actor-isolated methods).
- `ListDetailRowDescription` and its `make` take a `viewKind` (not in the Gate 1 interface): a sighted "Available" row has no pill, so a blind row and a sighted available row cannot be told apart without it.
- Budget year match (`stats.year == detail.year`) is a defensive addition by the test-writer; `StatsService.stats(for:)` is already keyed by year.
- The budget `spent` is per recipient and year, so it covers every list for that recipient, not only this list (the contract's row shape; accepted in Gate 1).
- Price stays in blind row labels (spec section 10 lists price as part of the label); the blind privacy test uses items without prices.

## Not done or partial

- The async stats-loading caller is not built (6c). Nothing in this story is wired to a screen.
- Left alone on purpose: an empty recipient name would give "For  · 2026" and "Add the first item to 's list." (avatar falls back to "?"); a whitespace-only theme passes through as a non-nil line; an archived own list reads "Nothing here yet / Items will show up here when someone adds them." with the gift tile, which is slightly odd wording for your own list (flag for the 6b screenshot review).
- Unpinned by tests: UUID case differences in `recipientId`, a co-owner on an archived list, multi-character uppercasing for the avatar initial, a sighted `.partial` item with nil `quantityPurchased`.
- The header sentence ("Add the first item to get started.") and the empty card copy both appear on an empty list: the spec's own design (4.3 rules 4 and 5 versus section 7).
- No visual check (no UI in this story).
