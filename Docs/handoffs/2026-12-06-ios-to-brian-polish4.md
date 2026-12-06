# iOS to Brian: POLISH4 (R10, Record purchase keyboard)

Branch `feat/polish4-keyboard-done`, from `feat/polish3-a11y-chips-cost` (POLISH3 not yet merged). One story, one commit. Report: `Docs/reports/POLISH4-1-keyboard-done.md`.

## Contract issues found
None. No API, model or capability change.

## What changed
- Record purchase sheet: keyboard toolbar "Done" (label "Done", id `buy.keyboardDone`) at all sizes. It drops focus from whichever field has it (cost, store, confirmation, tracking, notes) and does nothing else. The cost field's focus-lost reveal of the error is unchanged (so after "abc" then Done the error may already show).
- `.scrollDismissesKeyboard(.interactively)` was already on the sheet; unchanged.
- Production side effect: the sheet content is wrapped in a `NavigationStack` with the bar hidden, because a keyboard toolbar did not render without a navigation container. This is outside the Gate 1 file list (`RecordPurchaseQuickSheet.swift`); decided by the Orchestrator.
- Tests: five Done tests (default and accessibility 5, "abc" and "20", Notes), accessibility 5 "abc, Done, submit reveals the error, nothing sent"; the vacuous cost-row midY check replaced; screenshot pack typedCost gains frames 04 (keyboard up) and 05 (after Done). One older test now swipes from the cost field.
- `Docs/backlog.md` B-10: the undiagnosed verify failure (capture the failing stage before rerunning).

## Anything the API team must do
Nothing.

## For you
- Zip with manifest: `build/polish4-shots.zip` (`manifest.json` inside `build/polish4-export/`).
- Not committed by me, left as they were: modified `Docs/design/ios-spec-01-dashboard.md`, `ios-spec-02-list-detail.md`, `review-polish1-2026-12-05.md`.
- Observation for the design chat: at accessibility 5 the two-line "Record purchase" label touches the pill's top and bottom edges.

## PROGRAM.md section 9 line
POLISH4 (R10): Record purchase sheet gets a keyboard Done button and the cost-row test is no longer vacuous; branch `feat/polish4-keyboard-done`, waiting for Brian to push.
