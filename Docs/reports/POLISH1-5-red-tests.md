# POLISH1-5 red tests (B2 Record anyway, B3 cost entry)

Written against `Docs/reports/POLISH1-5-gate1.md` only. No production code touched. Branch `feat/polish-dsh1-lst1`, nothing committed.

The quick sheet's model type is `RecordPurchaseModel` (`RecordPurchaseQuickSheet` wraps `RecordPurchaseQuickContent`, which holds it).

## Tests added or changed, per criterion

Test paths below are under `ChristmasTracker/ChristmasTrackerTests/`; UI paths are under `ChristmasTracker/ChristmasTrackerUITests/`.

| Criterion | File | Change |
|---|---|---|
| 1 parser | `Features/Purchases/RecordPurchaseGroupingParsingTests.swift` | NEW. "1,234.50" (en_US) and "1.234,50" (de_DE) are 1234.50, plus 999,999.99, the 999999.99 / 1000000 edge (grouped and plain), clear rejections ("abc", "12.345", "0", "-5", "", second separator, 3 decimals after grouping), and the form state accepting a grouped amount. |
| 1 parser | `Features/Purchases/RecordPurchaseTotalCostParsingTests.swift` | EDITED. Removed assertions that are now wrong or ambiguous under lenient grouping: en_US "12,50" and "1,234.50" rejected; de_DE "12.50" and "1.234,50" rejected; the foreign-separator test; mixed forms "1,2,3", "1,2.3", "1.2,3" etc.; "1,234.", ",234.50", "1.234,", ".234,50" as grouping rejections. Kept: spaces and underscores rejected, second decimal separator rejected, signs, letters, ranges. |
| 1 parser | `Features/Purchases/RecordPurchaseQuickFixRoundTests.swift` | EDITED. "1,234.50" dropped from the "cost the parser rejects" list. |
| 2 issue | `Features/Purchases/TotalCostIssueTests.swift` | NEW. nil for valid text, `.unreadable` (empty, blank, letters, 3 decimals, zero, negative, lone symbols), `.tooLarge` (above 999,999.99, with and without grouping), the 999999.99 / 1000000 / 1000000.01 edge, 1000000.001 is `.unreadable`, locale (de_DE), and agreement with `parseTotalCost`. |
| 3 copy | `Features/Purchases/QuickCostErrorCopyTests.swift` | NEW. Exact strings "Enter an amount like 24.99" and "Enter an amount under $1,000,000"; hygiene; `primaryTitle` rule pinned. |
| 4 model | `Features/Purchases/RecordPurchaseCostRevealTests.swift` | NEW. Uses `makeRecordPurchaseModelSUT` (existing harness, `GatedPurchaseRecorder`). Hidden until revealed; blur reveals `.unreadable` / `.tooLarge`; empty blur reveals `.unreadable`; valid blur reveals nothing; disabled tap reveals (empty too) and sends nothing (`repo.callCount == 0`, no finish); valid edit clears; invalid-to-invalid edit updates live; label unchanged by a reveal; a valid amount still records after a fix. |
| 5 button | `Features/Purchases/QuickBudgetConfirmHintTests.swift` | NEW. Exact hint strings, two decimals and grouping, rounding, apostrophe name, hygiene, equality with the block headline plus a full stop. Compared through `NonBreakingText.spoken`. |
| 5 button | `Features/Purchases/QuickSheetRecordAnywayScanTests.swift` | NEW scan. `buy.warn.confirm` has no `role: .destructive`, no destructive tint, no inline or destructive fill; it is styled by a named variant found from the button (not hard-coded) and defined under `DesignSystem/Components`; it carries `confirmHint(overBy:` and `confirmHint(overTotalBy:` as `.accessibilityHint`; labels and ids unchanged; the destructive sheet keeps `DestructiveFillButtonStyle`; `buy.cost.error` exists with an icon, `Color.textPrimaryColor`, not cranberry, read from `revealedCostIssue` and `costErrorText(for:`; `buy.submit` stays and the view calls `recordTappedWhileDisabled()` and `costFieldDidLoseFocus()`; the primary title rule is unchanged; `RecordPurchaseFormFields.swift` is untouched. |
| 5 scans | `Features/Purchases/RecordPurchaseQuickSheetScanTests.swift` | EDITED. `fillOnlyInTheSheetFile` became `noFillInTheSheetFile` (sheet has no `DestructiveFillButtonStyle` and no `role: .destructive`; no cranberry fill under Features, App; fills only in the destructive sheet and `DesignSystem/Components`). Identifier test now also requires `buy.cost.error`. |
| 5 scans | `Features/Lists/ListDetailSheetsScanTests.swift` | EDITED. `fillOnlyInTheDestructiveSheet`: the quick sheet is no longer allowed; fills must be the destructive sheet plus at most one `DesignSystem/Components` file. |
| 5 scans | `DesignSystem/ButtonChromeScanTests.swift` | EDITED. The `quickSheetFillFile` exemption is removed; `destructiveFillFiles` is now the destructive sheet plus `DesignSystem/Components/AppButtonStyles.swift` (the named variant's file). These two tests still pass today (the quick sheet's role and fill pass them either way); the red evidence for the quick sheet is in the two scan tests above. |
| 5 scans | `DesignSystem/DestructiveColorTests.swift` | CHECKED, NO CHANGE. It tests only the colour's resolved values and never mentions the exemption. |
| 6 UI | `UITestIdentifiers.swift` | Added `Buy.costError = "buy.cost.error"`. |
| 6 UI | `Pages/BuySheetScreen.swift` | Added `costError` and `replaceCost(_:)`. |
| 6 UI | `ListDetailPurchaseUITests.swift` | Added `testLST25_costEntry_groupingIsValidAndTheErrorsAreRevealedByTheTap` (mock lane, fixture `standard`, reuses `openList` and `openSheet`). Edited `testBuy_opensTheSheetAndPrimaryIsDisabledUntilACostIsTyped`: the `isEnabled == false` assertion on `buy.submit` is replaced by "no `buy.cost.error` before the field is used", because the spec keeps the button tappable. |

## Raw failing output

`scripts/test.sh` hides the compiler errors, so the xcresult was read.

```
destination: platform=iOS Simulator,id=75A7BAE2-47DA-428F-BE13-B49B9135A6B9 (iPhone 17, iOS 27.2)
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
WARNING: no tests ran
--- result bundle: /tmp/ct-results-1796445178.xcresult ---
```

From `xcrun xcresulttool get build-results` (39 errors, all missing interface, none anything else):

```
Testing cancelled because the build failed.
Type 'QuickBudgetCheckCopy' has no member 'confirmHint'                (QuickBudgetConfirmHintTests.swift:22, :26)
Cannot find type 'TotalCostIssue' in scope                              (TotalCostIssueTests.swift:21; QuickCostErrorCopyTests.swift:29)
Type 'RecordPurchaseQuickCopy' has no member 'costErrorText'            (QuickCostErrorCopyTests.swift:19, :24, :29)
Type 'RecordPurchaseFormState' has no member 'totalCostIssue'           (TotalCostIssueTests.swift:22)
Value of type 'RecordPurchaseModel' has no member 'revealedCostIssue'   (RecordPurchaseCostRevealTests.swift, many lines)
Value of type 'RecordPurchaseModel' has no member 'costFieldDidLoseFocus'      (same file)
Value of type 'RecordPurchaseModel' has no member 'recordTappedWhileDisabled'  (same file)
```

UI test run (`scripts/ui-test.sh Full --only ListDetailPurchaseUITests/testLST25_... --workers 1`) exits 1: `no tests matched selection ... or none ran`. The log (`/tmp/ct-ui-test-1.log`) shows the same unit-target compile errors (the script builds both targets together). No error came from a UI test file, so the UI test sources compile.

The scan tests (`QuickSheetRecordAnywayScanTests`, the edited quick sheet and list-detail scans) cannot run until the unit target compiles. Once it does they fail today for these reasons: the sheet still has `role: .destructive` and `DestructiveFillButtonStyle`; there is no `buy.cost.error`, `confirmHint` or `recordTappedWhileDisabled` in the views.

## Deviations and assumptions

- `confirmHint` is assumed to be static on `QuickBudgetCheckCopy` with exactly `confirmHint(overBy:recipientName:)` and `confirmHint(overTotalBy:)`, without a currency or locale argument (the spec lists none). The tests assume USD, en_US text. If the implementer needs the currency and locale, that is a contract gap to settle at Gate 1.
- The hint strings are compared through `NonBreakingText.spoken`, so non-breaking spaces in the money pair are tolerated.
- Lenient grouping makes a few old rejections ambiguous ("12,50" in en_US, "12.50" in de_DE, mixed forms). I removed them instead of pinning either way, as the spec allows lenient grouping.
- The named variant's name is unspecified, so the scan finds it from the button's `.buttonStyle(...)` argument and checks it is defined under `DesignSystem/Components`. It forbids the destructive fill, `.bordered` and `.plain`, and a bare `PrimaryButtonStyle())`. `ButtonChromeScanTests` exempts `DesignSystem/Components/AppButtonStyles.swift`, which the spec names. If the variant lands in a sibling file, that constant must change.
- The existing UI assertion that `buy.submit` is disabled was removed (see the table). The spec says the button stays tappable, and a disabled XCUI element cannot reveal the error.
- `buy.cost` uses a decimal pad (`.keyboardType(.decimalPad)`), so `typeText("abc")` and `typeText("1,234.50")` may not find keys on the software keyboard. LST-25 follows the spec text. If it fails on key lookup, the implementer or orchestrator must decide: paste the text, connect the hardware keyboard, or change the keyboard type.
- `replaceCost` clears the field by typing delete keys, then types the new text.

## Not done or partial

- The LST-25 UI test was never executed, so it has not been seen failing at the assertion level. The build stops first because the unit target does not compile yet. It is red only in the sense that `buy.cost.error` and the grouping do not exist.
- The scan tests were never run for the same reason, so their regex and segment extraction (button segment, variant name) are unproven against real new code and may need a small adjustment once the implementer's shape is known.
- The model tests were not run, so the red state is a compile failure, not assertion failures.
- No snapshot, Dynamic Type or large-text UI coverage of the error row was added; the Gate 1 criteria do not require it.
- Not checked: the Smoke flake check (`--repeat 5`); it needs the implementation.

## Gate 2 fixes

Changes, tests only, no production edits (all under `ChristmasTrackerTests/Features/Purchases/`):

1. Restored in `RecordPurchaseTotalCostParsingTests.swift` (all pass against the implementation):
   - `foreignSeparatorIsRejected`: ".50" and "12." in de_DE; ",50" and "12," in en_US.
   - ",234.50" (en_US) and ".234,50" (de_DE) in the grouping-rejection lists.
   - Mixed forms "1,2,3", "1,2.3", "1.2,3" (en_US) and "1.2,3", "1,2.3" (de_DE) in the multiple-separator lists.
   - "12,50" rejected in en_US (back in `enUSRejectsFormats`) and "12.50" rejected in de_DE (back in `deDERejects`).
   - The `== nil` assertions in `localeDecidesSeparator`.
   - Only "1,234.50" and "1.234,50" stay out of the rejection lists, since Gate 1 makes them valid. Every restored pin passed, so none was left out.
2. Wrapped every line over 120 characters in `QuickSheetRecordAnywayScanTests`, `QuickBudgetConfirmHintTests`, `RecordPurchaseGroupingParsingTests` and `TotalCostIssueTests` (a grep for 121 or more characters over all new and edited test files in the folder finds none).
3. Added `errorReturnsImmediatelyAfterAFix` in `RecordPurchaseCostRevealTests.swift`. After a revealed error is fixed, `revealedCostIssue` is nil while the text is valid, and the next invalid edit shows the error at once (".unreadable", then ".tooLarge") with no new blur or tap.

`scripts/test.sh` after the changes:

```
--- xcodebuild exit status: 0 ---
--- tests: 6776 passed, 0 failed, 0 skipped ---
```

`scripts/verify.sh` raw summary:

```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  11s  build
  15s  configuration check
 120s  unit tests
  60s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  20s  release script tests
   1s  destination script tests
   9s  simulator lock script tests
   0s  ui-test script tests
 242s  total
=== verify: OK ===
```

Not run in this round: the LST-25 UI test (verify.sh runs the Smoke plan only).
