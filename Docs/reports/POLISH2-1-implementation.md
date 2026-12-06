# POLISH2-1 implementation

## Changes
- New `Features/Purchases/ViewState/RecordSheetButtonPlacement.swift`: `RecordSheetButtonPlacement` (`.pinned` / `.inScroll`, `init(isAccessibilitySize:)`) and `RecordSheetScrollAnchor.cost` (proxy id).
- `RecordPurchaseQuickSheet.swift`: reads `@Environment(\.dynamicTypeSize).isAccessibilitySize` through the placement type. At `.inScroll` (form step only; not budget, expired or not-allowed) `formButtons` is the last item of the scroll content and the bottom bar is empty; otherwise the pinned bar is unchanged. `ScrollViewReader` wraps the ScrollView; `scrollTo(anchor id, anchor: .bottom)` runs when the cost field gains focus, when `revealedCostIssue` appears, and again on `keyboardDidShowNotification` while the field is focused (async notifications sequence in `.task`, no delays). `interactiveDismissDisabled(model.isSubmitting)` unchanged. `barBackground()` moved from `formButtons` to the pinned use only.
- `RecordPurchaseQuickForm.swift`: cost row and its error wrapped in one VStack with `.id(RecordSheetScrollAnchor.cost)`; new `onCostFocusChange: (Bool) -> Void` parameter.
- All identifiers kept; no new ones.

## Commands and results
- `scripts/build.sh`: `** BUILD SUCCEEDED **`
- `scripts/test.sh`: `--- tests: 6783 passed, 0 failed, 0 skipped ---`
- `scripts/ui-test.sh Full --only ListDetailPurchaseLargeTextUITests`: `run 1: pass, 3 passed, 0 failed, 0 skipped` / `--- overall: pass ---`
- `scripts/ui-test.sh Full --only ListDetailPurchaseUITests`: `run 1: pass, 9 passed, 0 failed, 0 skipped` / `--- overall: pass ---`

(`ui-test.sh` needs the plan argument, so `Full` was passed before `--only`.) One attempt, no failures, no flakes.

## Deviations / not done
- Visual screenshot not captured.
- Keyboard fallback in the UI test not exercised here; the test passed (whichever path it took was not recorded).
- Sheet file is about 340 lines, under the 400 limit; no helper view file needed.
