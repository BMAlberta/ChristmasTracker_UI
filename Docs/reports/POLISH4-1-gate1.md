# POLISH4-1 Gate 1: keyboard Done on the Record purchase sheet (R10)

Branch `feat/polish4-keyboard-done` from `feat/polish3-a11y-chips-cost`. One story, solo path (no new interface, no logic change; the
sheet's purchase and confirmation logic is untouched). Gate 2: convention-reviewer.

## Contract slice
None. No API, model or capability change.

## Acceptance criteria
1. A keyboard toolbar with a "Done" button on the Total cost field, at every Dynamic Type size. Done sets focus to false and does nothing
   else (no submit, no new validation, no change to the revealed-error behaviour; the existing focus-loss reveal stays as it is).
2. `.scrollDismissesKeyboard(.interactively)` stays on the sheet's scroll content (already present; do not use `.immediately`).
3. Done: VoiceOver label "Done", identifier `buy.keyboardDone`.
4. Dimmed-but-tappable submit unchanged. Normal sizes keep the pinned buttons; accessibility sizes keep them at the end of the scroll content.

## Tests (UI, mock lane, `ListDetailPurchaseLargeTextUITests`)
- Keyboard up, tap `buy.keyboardDone`: keyboard gone, typed text unchanged (valid and invalid).
- Accessibility 5: type "abc", tap Done, `buy.submit` hittable, tap it: "Enter an amount like 24.99" shown, no purchase sent (sheet still up).
- Replace the vacuous `testPOLISH3_2_defaultSize_labelAndFieldShareOneLine` midY check and add to the accessibility 5 tests: field width
  at least 60% of the sheet width, field top below the label's bottom.
- Screenshot pack `testScreenshotPack_typedCost`: after the shots with the keyboard up, also a frame with the keyboard dismissed by Done.

## Scope (files)
- `ChristmasTracker/ChristmasTracker/Features/Purchases/Views/RecordPurchaseQuickForm.swift` (toolbar on `costField`)
- `ChristmasTracker/ChristmasTrackerUITests/UITestIdentifiers.swift`, `Pages/BuySheetScreen.swift`
- `ChristmasTracker/ChristmasTrackerUITests/ListDetailPurchaseLargeTextUITests.swift`, `ListDetailPurchaseScreenshotPackUITests.swift`
- `Docs/backlog.md` (verify-failure entry), `Docs/reports/POLISH4-*.md`, handoff

New interface: no.
