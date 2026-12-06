# POLISH2-1: Record purchase sheet at accessibility sizes (R2)

Path: full pipeline (Gate 1 `POLISH2-1-gate1.md`, test-writer, implementer, convention-reviewer PASS, acceptance-reviewer APPROVE). Branch `feat/polish2-record-sheet-a11y`.

## What changed

- New pure type `RecordSheetButtonPlacement` (`.pinned` / `.inScroll`, `init(isAccessibilitySize:)`) and the anchor constant `RecordSheetScrollAnchor.cost`, `Features/Purchases/ViewState/RecordSheetButtonPlacement.swift`.
- `RecordPurchaseQuickSheet.swift`: reads `dynamicTypeSize.isAccessibilitySize` through the type. At `.inScroll`, on the form step only, "Record purchase" and "Cancel" are the last items of the scroll content. `ScrollViewReader` scrolls to the anchor (`anchor: .bottom`) when the cost field gains focus, when the cost error appears, and again on `keyboardDidShowNotification` while focused (async notification sequence in `.task`, no delays). `interactiveDismissDisabled(model.isSubmitting)` unchanged.
- `RecordPurchaseQuickForm.swift`: cost row and its error share one VStack with the anchor id; new `onCostFocusChange` callback.
- No new accessibility identifier. Budget step, expired and not-allowed states and all normal-size layouts keep the pinned bar.
- Tests: `RecordSheetButtonPlacementTests` (both branches), `RecordSheetButtonPlacementScanTests`, UI class `ListDetailPurchaseLargeTextUITests` (3 tests). No existing test edited.

## Commands and raw results

- `scripts/test.sh` (implementer): 6783 passed, 0 failed, 0 skipped.
- `scripts/ui-test.sh Full --only ListDetailPurchaseLargeTextUITests`: `run 1: pass, 3 passed, 0 failed, 0 skipped, 108s, exit 0`.
- `scripts/ui-test.sh Full --only ListDetailPurchaseUITests` (implementer): 9 passed.
- Red proof (orchestrator): the two modified view files were stashed and the large-text class run on the old layout: `--- first failures ---` `testPOLISH2_1_accessibility5_buttonsScrollWithTheForm()` and `testPOLISH2_1_accessibility5_costAndErrorAreVisibleAboveTheButtonsWithTheKeyboardUp()`, `--- overall: FAIL ---`. The files were restored (`git stash pop`).
- `scripts/verify.sh` (after the last change): `=== verify: OK ===`, 269s total.

## Keyboard

The simulator showed a software keyboard in the run: attachment text `POLISH2-1 keyboards.count=1 branch=keyboard-up assertions RAN`. The "above the keyboard" assertions executed.

## Tool status

All scripts ran. SourceKit showed "cannot find type" and "No such module" errors in the editor while the build was green; they are index noise, not build errors.

## Deviations

- Spec 02 section 17, cited by the prompt and the review, does not exist (the file ends at section 15). The R2 text in the review and the prompt agree, so they were followed.
- The reveal-on-focus, reveal-on-error and keyboard-notification scrolling is not gated on accessibility size, so it also runs at normal sizes (acceptance reviewer note). Accepted: the normal-size layout and tests are unchanged and it only scrolls a field into view.
- `RecordPurchaseQuickSheet.swift` uses `UIResponder.keyboardDidShowNotification` with only `import SwiftUI` (compiles; convention reviewer flagged as style only).

## Verified how

Run in the simulator: the three UI tests, the old-layout red check, the 9 existing purchase UI tests, unit and scan tests. Checked by reading code only: the budget step, expired and submitting-state behaviour. No screenshot was taken or looked at for this story.

## Not done or partial

- No accessibility 5 screenshot of the new sheet was captured or viewed in this story (the pack frames come in POLISH2-2).
- Budget-step buttons stay pinned at accessibility sizes (not in the brief).
