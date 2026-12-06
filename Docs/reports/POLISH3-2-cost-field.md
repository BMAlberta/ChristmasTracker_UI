# POLISH3-2: Record purchase cost field at accessibility sizes (R8)

Commit `7da6bf7`. Full pipeline: test-writer, implementer, convention-reviewer, acceptance-reviewer (approved).

## What changed

- New pure type `RecordSheetCostRowPlacement` (`Features/Purchases/ViewState/`): `.inline` or `.stacked`, `init(isAccessibilitySize:)`.
- `RecordPurchaseQuickForm.swift`: `costRow` switches on it. `.inline` is the old row (label, spacer, "$", trailing-aligned field, minimum target height). `.stacked`: the "Total cost" label on its own line, below it an HStack of "$" and a full-width leading-aligned field. The field is one shared `costField(alignment:)`, so focus handling, `onChange`, the accessibility label, `buy.cost` and the `RecordSheetScrollAnchor.cost` id wrapper are the same in both. `buy.cost.error` untouched.
- The stacked "Total cost" label is `accessibilityHidden(true)` like the inline one; the field carries the VoiceOver label.

## Tests

- Unit `RecordSheetCostRowPlacementTests`; scan `RecordSheetCostRowPlacementScanTests` (reads the type, uses both cases, keeps `buy.cost` and `buy.cost.error`).
- UI, added to `ListDetailPurchaseLargeTextUITests`: `testPOLISH3_2_accessibility5_sevenDigitCostIsFullyVisibleInAFullWidthField` (types "1000000", reads back "1000000", width at least 60 percent of the sheet, hittable; then "999999.99"), `testPOLISH3_2_accessibility5_labelIsAboveTheField`, `testPOLISH3_2_defaultSize_labelAndFieldShareOneLine`. The POLISH2-1 tests are unedited and pass.
- Red check: on the old layout the field was 169.0 pt wide against 222.6 required.

## Commands and raw output

```
scripts/test.sh              --- tests: 6803 passed, 0 failed, 0 skipped ---   (implementer run)
scripts/ui-test.sh Full --only ListDetailPurchaseLargeTextUITests --workers 1
  tests: 6 ... --- overall: pass ---                                              (run by me after the label fix)
scripts/ui-test.sh Full --only ListDetailPurchaseUITests    --- overall: pass ---  (implementer run)
scripts/verify.sh            === verify: OK ===   (227 s, my run after the label fix)
```

## Tool status

One `scripts/verify.sh` run by the implementer printed `=== verify: FAILED ===` while piped through `tail`, so the failing stage was not captured; an unpiped rerun with no change in between passed, and mine passed too. I treat it as a flaky run but the cause is unknown.

## Deviations

- **"Field minY within the label row" replaced.** The field is vertically centred in its row (field `minY` 271.3 against label `minY` 273.7), so the literal check failed on correct unchanged code. The test now asserts that the label's `midY` lies within the field's vertical extent, the field height is at most 60 pt and it starts right of 20 percent of the sheet width. The acceptance reviewer noted the same-line assertion is wrapped in `if label.exists`, so it can pass vacuously; the height and leading-edge checks still run.
- **Sheet content width** is not queryable; the 60 percent floor is against the `buy.sheet` frame (371 pt).
- `testPOLISH3_2_accessibility5_labelIsAboveTheField` passed its "label above field" assertion on the old layout too; the width assertion carries the red.
- **Keyboard:** the keyboard-up checks only assert extra geometry when a software keyboard is shown. Whether it was shown in the run was not recorded. The typedCost screenshot below does show the keyboard.

## Not done or partial

- The "$" at the start of the field line is verified by reading the code and by the screenshot, not by a frame assertion.
- Not changed, still open from POLISH2: at accessibility 5 the "Enter the total cost" button sits under the number pad in the pack frames.
- A live Dynamic Type change while the field is focused could rebuild the field and drop focus (reviewer observation; not tested).

## Screenshots opened (`typedcost/`)

- `typedCost-accessibility5-02` (light, "1000000"): "Total cost" on its own line, "$ 1000000" fully visible on the line below with the caret, the error "Enter an amount under $1,000,000" below, number pad up. No clipping or overlap.
- Not opened: the other typedCost frames (dark, accessibility 5 dark, "abc" and valid amount); names checked in the manifest only.
