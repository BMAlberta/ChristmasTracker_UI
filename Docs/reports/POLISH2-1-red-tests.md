# POLISH2-1 red tests

## Files (all new; no existing test, production, .claude, contract or LocalPackages file touched)

1. `ChristmasTracker/ChristmasTrackerTests/Features/Purchases/RecordSheetButtonPlacementTests.swift` (Swift Testing). `makeSUT(isAccessibilitySize:)`; asserts false -> `.pinned`, true -> `.inScroll`, and the two cases differ.
2. `ChristmasTracker/ChristmasTrackerTests/Features/Purchases/RecordSheetButtonPlacementScanTests.swift` (scan, same helpers as `RecordPurchaseQuickSheetScanTests`). Sheet plus form: reads `dynamicTypeSize` and `isAccessibilitySize` through `RecordSheetButtonPlacement(isAccessibilitySize:` and switches on `.inScroll`/`.pinned`; has `ScrollViewReader`, `.scrollTo(`, `.id(`, no digit in a `scrollTo(...)` call, no `contentOffset`; `.interactiveDismissDisabled(model.isSubmitting)` kept in the sheet and no `interactiveDismissDisabled` line mentions the size or placement; `"buy.submit"` and `"buy.cancel"` still present.
3. `ChristmasTracker/ChristmasTrackerUITests/ListDetailPurchaseLargeTextUITests.swift` (mock lane, `ListDetailUITestCase`, reuses `BuySheetScreen`, no edits to it):
   - `testPOLISH2_1_accessibility5_costAndErrorAreVisibleAboveTheButtonsWithTheKeyboardUp`: accessibility5, tap `buy.cost` directly (no `typeCost` swipe loop), type "abc", tap submit to reveal the error; asserts `buy.cost` and `buy.cost.error` hittable, neither frame intersects the union of `buy.submit` and `buy.cancel`; when `app.keyboards.count > 0` also asserts both end above the keyboard's top. Fallback when no software keyboard: same geometry asserted without the keyboard, noted in the failure messages (`keyboardFallbackNote`) and in the file header.
   - `testPOLISH2_1_accessibility5_buttonsScrollWithTheForm`: `buy.cancel` frame changes after swiping the sheet (not pinned).
   - `testPOLISH2_1_defaultSize_buttonsStayPinnedBelowTheCostField`: default size, `typeCost("abc")`, tap submit, error shown; submit and cancel frames unchanged after a sheet swipe, `buy.cost` above `buy.submit`. This one is expected to PASS already (regression guard); the other two UI tests are expected red until implemented.

## Observed red reason

Command: `scripts/test.sh ChristmasTrackerTests/RecordSheetButtonPlacementTests`

```
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
WARNING: no tests ran
```
Compile errors in /tmp/ct-test.log (only these; none in the UI test target or elsewhere):
```
RecordSheetButtonPlacementTests.swift:15:56: error: cannot find type 'RecordSheetButtonPlacement' in scope
RecordSheetButtonPlacementTests.swift:16:9: error: cannot find 'RecordSheetButtonPlacement' in scope
RecordSheetButtonPlacementTests.swift:31:17: error: cannot find 'RecordSheetButtonPlacement' in scope
```
That is the expected red (the type does not exist). The scan tests are in the same target, so they are also blocked by that compile error; once the type exists they should fail on the missing wiring (nothing in the sheet/form reads `dynamicTypeSize` or uses `ScrollViewReader` today; only `ScrollView` at sheet line 65).

## UI target compile check

A first `scripts/test.sh` run also built the UI test target and showed two errors in my new file (main actor-isolated `submit`/`cancel` used from nonisolated helpers). Fixed by marking the two helpers `@MainActor`. The second run shows zero errors in any `*UITests` file, so the UI target compiles. The UI tests were NOT run (full UI suite and per-class UI run not requested; simulator keyboard availability therefore not observed).

## Notes / risks for the implementer

- `typeText("abc")` on a decimalPad field follows LST-25 (`replaceCost("abc")`); the invalid-cost tap is expected to reveal `buy.cost.error`.
- At accessibility5 the submit button sits at the end of the scroll content, so the UI test swipes up to make it hittable (bounded to 4 swipes) before tapping; the implementer's scroll-to-anchor must keep the cost row and error visible afterward, which is what the intersect assertion checks.
- No new accessibility identifier was needed.

## Follow-up: keyboard branch made visible, UI run

Changes to `ListDetailPurchaseLargeTextUITests.swift` (no weakening): after the first tap, a second tap if `app.keyboards.count == 0`; `keyboards.count` and the branch are printed with NSLog and stored as a keepAlways XCTAttachment inside an XCTContext activity; the result of `scrollUntilHittable` is now XCTAssertTrue'd.

Command: `scripts/ui-test.sh Full --only ListDetailPurchaseLargeTextUITests`
```
run 1: pass, 3 passed, 0 failed, 0 skipped, 108s, exit 0, bundle /tmp/ct-ui-results-Full-1796494681-1.xcresult
--- overall: pass ---
```
Keyboard branch (grepped from the xcresult attachment data): `POLISH2-1 keyboards.count=1 branch=keyboard-up assertions RAN`. So the keyboard-up assertions executed, not the fallback.

IMPORTANT FINDING: all three UI tests PASS against the current (unimplemented) code, including the accessibility 5 ones. They are therefore NOT red and do not yet prove the new behaviour. Likely reasons (not investigated further): the current pinned bar at accessibility 5 with the keyboard up may not overlap the field/error in this layout (the keyboard covers the bar), and `buy.cancel` may move on a sheet swipe because the sheet content scroll shifts it in the accessibility tree. A discriminating assertion needs to be decided by the Orchestrator (for example, with the keyboard dismissed, `buy.submit` must be below the form's last row after scrolling to the end and the frames must move together with `buy.cost` on a swipe). Only the unit test and scan tests are red (compile error).
