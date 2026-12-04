# LST1-10: priority copy in the Add and Edit item forms and Item detail

Branch `feat/lst1-list-detail`. Solo path: one implementer; convention-reviewer passed (no hard blocks, three warnings, one follow-up round). Decision D8 of `Docs/reports/LST1-gate1.md`. Contract CONFORMANT, revision 51. No API models: `priority` stays an `Int` 1 to 10 on the wire.

## What changed

- The Add and Edit item forms said "1 = Low priority, 10 = High priority" (found in the LST1-0 audit), which is backwards: the server and the list screen use 1 as the highest priority (1 to 3 High, 4 to 6 Medium, 7 to 10 Low; `ListItemPriority(apiValue:)` in `Features/Lists/ViewState/ListDetailItems.swift` is the single source).
- New `Features/Items/ViewState/ItemPriorityCopy.swift` (pure, nonisolated; every word comes from `ListItemPriority`): `helpText`, `stepperLabel(_:)`, `accessibilityValue(_:)`, `detailText(_:)`.
- `ItemFormFields.swift`: the stepper label shows the number and the word and updates live; the help text and an accessibility value use the new copy; range stays 1...10, default stays 5 (`AddItemView`).
- `ItemViewState.swift`: Item detail's `priorityText` uses `ItemPriorityCopy.detailText`.

New strings: help text `1 is the highest priority and 10 the lowest. 1 to 3 is High, 4 to 6 Medium, 7 to 10 Low.`; stepper label `Priority: 5 (Medium)`; accessibility value `5, Medium priority`; Item detail `High (2)`, `Medium (5)`, `Low (9)`.

## Commands and raw output

Red: the first tests were red only because `ItemPriorityCopy` did not exist (the target did not compile); they were not run against a failing assertion.

`scripts/test.sh` (after the follow-up): `tests: 6675 passed, 0 failed, 0 skipped`, exit 0 (the implementer noted the count rose by only 5 from 6670 for the added tests and found the suite 38 times in the result listing without reconciling the totals). `scripts/verify.sh`: `=== verify: OK ===`, 224 s (unit tests 117 s, ui smoke 57 s; `test-ui-test.sh` 29 passed, 0 failed).

UI: one run, `scripts/ui-test.sh Smoke --only ListDetailScreenUITests` (workers 3, 288 s, 12 tests): 11 passed, 1 failed, `ListDetailScreenUITests/testBuyOpensRecordPurchaseForThatItem`; it failed again alone (95 s) and again with this story's two production edits temporarily reverted (99 s), so it is independent of this change. It matches the Save Password family (backlog B-5b, the sheet swallowing the Buy tap); the result files give only counts, so the assertion message was not confirmed. No UI test asserts the new strings, no Dashboard or Full plan was run, so no known-red or Full statement is made.

## Tests

New `ItemPriorityCopyTests` (exact strings for 1 to 10, out-of-range values clamp, a drift pin that derives the band edges from `ListItemPriority` and checks the help text, source pins that `ItemFormFields` uses `ItemPriorityCopy` with range `1...10` and that `AddItemView` defaults to 5). No existing test was edited: `ItemRowStateTests` (expects "9") and `ItemDetailStateTests` (expects "8") pass unchanged.

## Deviations and open items

- The row state still says "Priority N" (`ItemViewState`); that state is now used by no screen (the old item section was removed in LST1-6c) and is logged with the dead types in backlog B-6.
- Item detail now reads `Low (9)` while the list screen shows the word alone ("Low"): different surfaces, same words and map.
- No screenshots were taken: no visual claims. `Package.resolved` shows an Xcode re-resolve and is not in the commit.
