# POLISH4-1: keyboard Done on the Record purchase sheet (R10)

## Status
Green. Attempts 1 and 2 (toolbar on `costField`, then on the form root) failed with the same signature and the stuck detector stopped. The
Orchestrator then put `RecordPurchaseQuickSheet.swift` in scope and chose option 1; that one attempt worked, so option 2 (UIKit
inputAccessoryView) was not needed.

## What changed
- `ChristmasTracker/ChristmasTracker/Features/Purchases/Views/RecordPurchaseQuickForm.swift`: `.toolbar { ToolbarItemGroup(placement: .keyboard) { Spacer(); Button("Done") { costIsFocused = false } } }`
  on the form's root `VStack` (label "Done", identifier `buy.keyboardDone`). Done only drops focus.
- `ChristmasTracker/ChristmasTracker/Features/Purchases/Views/RecordPurchaseQuickSheet.swift` (`RecordPurchaseQuickContent.body`): the content
  (ScrollViewReader, `.scrollDismissesKeyboard(.interactively)` unchanged, bottom-bar `safeAreaInset`) is now `sheetContent`, wrapped in
  `NavigationStack { sheetContent }` with `.toolbarVisibility(.hidden, for: .navigationBar)`. `appSheetChrome(detents: [.large])`,
  `interactiveDismissDisabled`, the finish/disappear handlers and the expiry task stay on the outside, in the same order, unchanged.
- Tests: `UITestIdentifiers.Buy.keyboardDone`, `BuySheetScreen.keyboardDone`; in `ListDetailPurchaseLargeTextUITests`: four
  `testPOLISH4_1_*_doneDismissesKeyboard_*` tests and `testPOLISH4_1_accessibility5_doneThenSubmitShowsTheErrorAndSendsNothing` (it does not
  assert the error is hidden after Done); the vacuous `if label.exists` guard in `testPOLISH3_2_defaultSize_labelAndFieldShareOneLine` is replaced by
  an existence assertion; `testPOLISH3_2_accessibility5_labelIsAboveTheField` also asserts field.minY >= label.maxY (60% width was already
  asserted in the accessibility 5 tests). Keyboard-dependent tests `XCTSkip` with the keyboards.count if no software keyboard shows.
- `ListDetailPurchaseScreenshotPackUITests.testScreenshotPack_typedCost`: frames 01-03 kept; 04 = keyboard up with Done; 05 = after Done, scrolled
  until Record purchase is hittable. Not run (the Screenshots plan is yours).
- `Docs/backlog.md`: B-10 (verify.sh tail failure, stage not captured; capture before rerunning).
- Diagnostic button dump removed from the test failure message.

## Reviewer fix: Done dismisses whichever field has focus
The Done toolbar is on the form root, so it also shows for Store name, Confirmation number, Tracking number and Notes. It first cleared only the
cost focus. `RecordPurchaseQuickForm` now has one `@FocusState private var focusedField: FocusedField?` (`cost, store, confirmation, tracking,
notes`); every field is `.focused($focusedField, equals: ...)` and Done sets `focusedField = nil`. The cost field behaviour is identical:
`onChange(of: focusedField)` calls `onCostFocusLost()` when the cost field loses focus (including moving to another field) and
`onCostFocusChange(isFocused)` only when the cost focus state changes. New test:
`testPOLISH4_1_defaultSize_doneDismissesKeyboardFromNotes` (tap "more", focus `buy.notes`, type, tap Done, keyboard gone, sheet still up).

## Keyboard availability
The simulator shows a software keyboard (keyboards.count > 0): no keyboard-dependent test was skipped (0 skipped in every run) and the Done
assertions ran.

## Layout check (NavigationStack wrap)
- Default size, pinned buttons: `testPOLISH2_1_defaultSize_buttonsStayPinnedBelowTheCostField` passes.
- Accessibility sizes, buttons at the end of the scroll content: `testPOLISH2_1_accessibility5_buttonsScrollWithTheForm` passes.
- POLISH3-2 tests (full-width field, label above, one line at default) pass; `ListDetailPurchaseUITests` 9/9 pass (re-run after the focus fix: 9/9) (sheet, detents and
  chrome behave as before). No screenshot comparison was taken.

## Commands and raw output
```
scripts/ui-test.sh Full --only ListDetailPurchaseLargeTextUITests --workers 1   (red, before the change)
run 1: fail, 6 passed, 5 failed, 0 skipped, 279s, exit 65
```
Attempt 1 / 2: `buy.keyboardDone is not above the keyboard` (no Done button of any kind in the button dump).
After the NavigationStack wrap:
```
run 1: fail, 10 passed, 1 failed, 0 skipped, 261s   (testPOLISH2_1_accessibility5_costAndErrorAreVisibleAboveTheButtonsWithTheKeyboardUp: "buy.submit is not reachable by scrolling")
```
Same test alone: failed again (deterministic). Cause: the test's app-level `swipeUp()` no longer scrolled the sheet with the keyboard
toolbar present; the test now swipes from the cost field (`sheet.cost.swipeUp()`, bounded 4). It passes with the keyboard-up geometry
assertions still running.
```
scripts/ui-test.sh Full --only ListDetailPurchaseLargeTextUITests --workers 1   (after the NavigationStack wrap)
run 1: pass, 11 passed, 0 failed, 0 skipped, 234s, exit 0
(after the focus-enum fix, with the Notes test)
run 1: pass, 12 passed, 0 failed, 0 skipped, 297s, exit 0
scripts/ui-test.sh Full --only ListDetailPurchaseUITests --workers 1
run 1: pass, 9 passed, 0 failed, 0 skipped, 165s, exit 0
scripts/test.sh (earlier, before the NavigationStack wrap)
--- tests: 6807 passed, 0 failed, 0 skipped ---
scripts/verify.sh (after the focus-enum fix, unpiped; last lines)
--- tests: 6807 passed, 0 failed, 0 skipped ---
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: step timings ===
   0s  derived spec
  10s  build
  15s  configuration check
 118s  unit tests
  60s  ui smoke
   5s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   1s  ui-test script tests
 230s  total
=== verify: OK ===
```

## Deviations
- SCOPE DEVIATION: `RecordPurchaseQuickSheet.swift` is outside the Gate 1 file list and was edited on the Orchestrator's decision. Change: the sheet
  content is wrapped in a `NavigationStack` with the navigation bar hidden. Why: a `ToolbarItemGroup(placement: .keyboard)` is only rendered
  inside a navigation/toolbar container; the sheet had none, and the Done button did not exist in the accessibility tree in attempts 1 and 2.
- `testPOLISH2_1_accessibility5_costAndErrorAreVisibleAboveTheButtonsWithTheKeyboardUp` changed (swipe source), a test edit outside the stated
  list of test changes but in the same file.
- The attempt 2 placement (toolbar on the form root) was kept; the toolbar is not on `costField` as the brief said, because it works at the same
  level as the NavigationStack and applies to the one field.

## Screenshots run (Orchestrator, 2026-12-06)

`CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailPurchaseScreenshotPackUITests`
-> `run 1: pass, 7 passed, 0 failed, 0 skipped, 667s`, `--- overall: pass ---`, bundle `/tmp/ct-ui-results-Screenshots-1796573851-1.xcresult`.
Export (`xcrun xcresulttool export attachments`): `build/polish4-export/` with `manifest.json`; zip `build/polish4-shots.zip`. Files are UUID-named; the
manifest maps them to `listDetailPurchase-typedCost-<mode>-<nn>`. typedCost frames: 01-03 as before, 04 keyboard up with Done, 05 after Done.

Opened: typedCost `light-04`, `dark-04` (Done above the number pad, normal size, Record purchase and Cancel above it), `accessibility5-05` and
`accessibility5-dark-05` (keyboard dismissed after Done: Record purchase and Cancel in view; no extra top inset or background change from the
NavigationStack wrap). Observation: at accessibility 5 the two-line "Record purchase" label is taller than the pill and its text touches the
pill's top and bottom edges; not caused by this story (not checked against POLISH3 frames).
Not opened: `accessibility5-04`, `accessibility5-dark-04`, `light-05`, `dark-05`, and the other scenarios' frames.

## Not done or partial
- Not opened: the frames listed above. Only the four named frames were looked at.
- `ListDetailPurchaseUITests` ran, and `verify.sh` ran with its smoke UI subset; the full `Full` plan was not run.
- No Dynamic Type sizes other than default and accessibility 5 were looked at on the wrapped sheet.
