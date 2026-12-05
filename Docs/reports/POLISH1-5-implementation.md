# POLISH1-5 implementation (B2 Record anyway, B3 cost entry)

Branch feat/polish-dsh1-lst1, nothing committed or pushed.

## What changed (production)

- `Features/Purchases/ViewState/TotalCostIssue.swift` (new): `enum TotalCostIssue { unreadable, tooLarge }`.
- `RecordPurchaseFormState.swift`: `parseTotalCost` now reads the locale's grouping separator in the whole part
  (first group 1 to 3 digits, then groups of exactly 3, so "1,234.50" en_US and "1.234,50" de_DE parse to 1234.50;
  "12,50" in en_US and "12.50" in de_DE are rejected rather than read as 1250 or 12.50). Max 999,999.99, two decimals,
  `Decimal` only. New `totalCostIssue(for:locale:)` (nil iff parse succeeds; `.tooLarge` for a readable positive amount
  above the maximum; else `.unreadable`).
- `RecordPurchaseQuickCopy.costErrorText(for:)`: exact strings from Gate 1.
- `RecordPurchaseModel.swift`: `revealedCostIssue`, `costFieldDidLoseFocus()`, `recordTappedWhileDisabled()`. A private
  flag is set by blur or an invalid tap; the issue is computed from the live text, so it is nil for valid text and
  follows edits. The flag is NOT cleared by a valid edit (typing a too large amount digit by digit passes through valid
  prefixes; clearing there hid the error again, seen in the first LST-25 run).
- `QuickBudgetCheckCopy.confirmHint(overBy:recipientName:)` and `confirmHint(overTotalBy:)` (currency and locale default
  to USD / en_US; the sheet passes the sheet's own). Same `MoneyText` formatter as the rest of the sheet.
- `DesignSystem/Components/AppButtonStyles.swift`: new `CranberryConfirmStyle` (named variant, cranberry fill, the
  destructive fill's contrast-tested label table, tokens only) and `PrimaryButtonStyle(dimmed:)` (default false).
- `RecordPurchaseQuickSheet.swift`: `buy.warn.confirm` is a plain `Button` (no role, no `destructiveTint`) with
  `.buttonStyle(CranberryConfirmStyle())` and `.accessibilityHint(confirmHint)` (one sentence per warning, recipient name
  = the warning's own, else the list's). `buy.submit` is no longer `.disabled` while the form is invalid: it looks
  disabled (`PrimaryButtonStyle(dimmed:)`, half opacity), stays tappable, and a tap while invalid calls
  `recordTappedWhileDisabled()` and sends nothing. It is `.disabled` only while submitting.
- `RecordPurchaseQuickForm.swift`: `@FocusState` on the cost field reports blur (`costFieldDidLoseFocus()`); inline error
  under the cost row (icon `AppIcons.alert` + text, both `textPrimaryColor`, `buy.cost.error`, one accessibility element
  whose label is the words, announced on appear). Present only while `revealedCostIssue != nil`.

## Changes outside production (flagged)

- `ChristmasTrackerUITests/Pages/BuySheetScreen.swift` `replaceCost`: the test-writer's helper tapped the field centre,
  which put the caret BEFORE the text, so the delete keys removed nothing ("abc1,234.50"; found with a temporary label
  diagnostic, removed again). Changed the tap to `cost.coordinate(withNormalizedOffset: CGVector(dx: 0.98, dy: 0.5)).tap()`
  (caret at the end). This is a helper fix, not a weaker assertion; no assertion was touched.
- No other test edits. LST-25 typing "abc": `typeText` works on the decimal pad (no key lookup failure), so the keyboard
  type was not touched.

## Deviations and judgement calls

- Test edit, scope extension approved by the Orchestrator: `RecordPurchaseFormValidityTests.swift` listed "1,234.50" as an
  invalid cost, contradicting Gate 1 criterion 1. Removed it from `invalidCosts` and added `("1,234.50", "1234.50")` to
  `validCosts` (the form state defaults to en_US, noted in a comment). Nothing else in that file changed.

- Accessibility not-enabled trait: SwiftUI has no public way to add it without disabling the button, so the disabled-looking
  submit carries no "dimmed" VoiceOver trait; its label "Enter the total cost" and the revealed error carry the meaning.
- Strict grouping (see above) instead of fully lenient grouping; allowed by Gate 1 ("lenient is fine").
- The `confirmHint` call sites in the sheet are written on one line each for the scan test, which searches for the literal
  text `confirmHint(overBy:` (a mechanical layout choice in production code; no test changed for it).

## Commands and raw output

`scripts/build.sh`: `** BUILD SUCCEEDED **`.

`scripts/test.sh` (first full run): `tests: 6772 passed, 2 failed`. Failures: `QuickSheetRecordAnywayScanTests/carriesTheHint`
(my multi-line call, fixed; rerun `scripts/test.sh ChristmasTrackerTests/QuickSheetRecordAnywayScanTests`:
`tests: 11 passed, 0 failed`) and `RecordPurchaseFormValidityTests/invalidCosts(text:)` (see blocked item).

UI, LST-25 plus touched classes, `scripts/ui-test.sh Full --only ListDetailPurchaseUITests --only ListDetailPurchasePathsUITests --workers 1`:
- Attempt 1 (before the model fix and helper fix): LST-25 failed "buy.cost.error vanished for a too large amount"
  (flag was cleared by a valid prefix).
- Attempt 2: LST-25 failed "Enter an amount like 24.99 is not equal to Enter an amount under $1,000,000" (helper caret bug).
- Attempt 3 (flag latch kept, helper tap fixed): `run 1: pass, 16 passed, 0 failed, 0 skipped, 315s, exit 0`;
  `ListDetailPurchaseUITests` 9 tests, `ListDetailPurchasePathsUITests` 7 tests, including
  `testLST25_costEntry_groupingIsValidAndTheErrorsAreRevealedByTheTap`. No Save Password sheet interference seen.
  (The error signature changed between attempts, so the stuck detector did not fire.)

`scripts/verify.sh` raw summary:
```
=== verify: build ===  ** BUILD SUCCEEDED **
=== verify: configuration check ===  check-config: all configuration values OK
=== verify: unit tests ===
--- xcodebuild exit status: 0 ---
--- tests: 6774 passed, 0 failed, 0 skipped ---
=== verify: ui smoke ===  --- overall: pass ---
=== verify: TrackerAPI package tests ===  (passed)
=== verify: OK ===
```
(An earlier verify run failed only on the stale test described under Deviations.)

## Not done or partial

- Screenshot sanity check: not performed (no screenshot was captured; the UI test asserts the structure).
- Other UI classes of the Screenshots plan (`ListDetailPurchaseScreenshotPackUITests`) were not run.
