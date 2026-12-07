# FRM1-4: Edit list

Branch `feat/frm1-forms`. Not committed, not pushed. `contract/` untouched.

## What changed

New, `Features/Lists/ViewState/EditListFormState.swift`: `EditListField`, `EditListFormState(list:)` (action bar in 7.2 order incl. "Check the email" and "No changes yet", errors and timing, `firstFieldWithError`, `isDirty`, `makeInput()` over `ListFormValidation.makeUpdateInput` with a typed email in the same update, `visibilityRows` with the stored Invite only / Friends only row first until changed), `EditListCoOwnerCard(list:)`, `EditListFailure.placement(for:)`.

Rewritten, `Features/Lists/Views/EditListView.swift` on `FormScreen`, `FormActionBar`, `FormCloseCircle`, `formDiscardGuard`, `keyboardDoneToolbar`: green header ("Edit list", "NAME's YEAR list", "Changes show for everyone" / "You can't change who it's for or the year."), banner (Retry + Dismiss; failed removal retries the removal via `EditRetry`), FIXED AFTER CREATION (person-hue tile, lock icons, not tappable), DETAILS, WHO CAN SEE IT, CO-OWNER card (Change/Remove, Add row, or buttonless row). Removal uses `CoOwnerRemoveConfirmation` unchanged and runs at once. 404 `MEMBER_EMAIL_NOT_FOUND` shows on the email field (icon + text) with the shipped message, nothing saved.

Other production edits:
- `FormRadioRow.swift`: `FormRadioRowLabel.make` fixes the double period ("Tommy D. Your child"). Test: `FormRadioRowLabelTests`.
- `InlineErrorBanner.swift`: optional `dismissIdentifier` (the test page needs `editList.bannerDismiss`).
- `AppIcons.swift`: `lock` (not in `all`).
- `FormDiscardGuard.swift` (FRM1-1 component): `confirmationDialog` replaced by `.alert` (see Findings).
- `ListFormValidation.selectableVisibilities` not changed; Create untouched.

Changes to existing or test-writer files (listed so none is hidden):
1. `MembersChildrenViewScanTests`: `listsViewBindings` now requires `EditListCoOwnerCard(` and `EditListFormState(` in EditListView (logic moved); Remove button window accepts `AppSize.minTarget` as the 44pt token; Try Again test now checks `onRetry: retry` and `retry()` (banner says Retry per spec 4.3) and drops the "no onRetry" line; the dialog test accepts `.alert(`.
2. `ListDetailFitSheetsScanTests`: Edit list removed from the fit-content list (spec D1: full-height sheet).
3. `EditListScreen` (test-writer page): `discardConfirm` and `discardKeepEditing` use `.firstMatch` (an alert button appears twice under `.any` with the same identifier, so tapping failed as ambiguous). Test bodies unchanged. `EditListFormStateTests`, `EditListCoOwnerCardTests`, `EditListFormUITests`, `UITestIdentifiers` untouched.

## Findings
- On this OS (iOS 27.2) a `confirmationDialog` renders as a popover with no Cancel / Keep editing button (screenshots taken). That also affects the FRM1-1 discard prompt on every form. I switched the Edit list removal confirmation and the shared discard prompt to `.alert` with the same title, message and buttons so the cancel button is visible. Create list also gets the alert through the shared guard. Please confirm this is acceptable.
- Subtitle used `Text("...\(year)")` which printed "2,031"; now `Text(verbatim:)` with `String(year)`.

## Commands and raw output
Attempts: unit 1) 2 scan failures (identifier literal, old structure) 2) fit-sheet scan 3) dialog scan, then green. UI: run 1 two failures (no Cancel button on popover, discard prompt), run 2 one (duplicate alert button match), run 3 green. Different signatures each time.

```
scripts/test.sh
--- xcodebuild exit status: 0 ---
--- tests: 7005 passed, 0 failed, 0 skipped ---

scripts/ui-test.sh Full --only EditListFormUITests
run 1: pass, 12 passed, 0 failed, 0 skipped, 304s, exit 0, bundle /tmp/ct-ui-results-Full-1796619731-1.xcresult
--- overall: pass ---

scripts/ui-test.sh E2E --only E2EWriteListTests
--- e2e: http://localhost:3011, api commit 14e105c, registration code provided: no ---
E2E: all tests skipped (nothing executed)

scripts/verify.sh
=== verify: prohibited frameworks in changed lines ===
   0s  derived spec
   9s  build
  15s  configuration check
 120s  unit tests
  57s  ui smoke
   7s  TrackerAPI package tests
   1s  import audit
  12s  release script tests
   1s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 230s  total
=== verify: OK ===
```

## Spec vs shipped differences (not decided)
(a) 422 `CANNOT_EDIT_ARCHIVED_LIST`: spec 4.3 says the sheet closes; shipped `ListScreenExit` (`archivedReadOnly.shouldLeaveScreen == false`) does not. Kept shipped: the error shows in the banner (message "Retry" is not offered since it is not retryable). `ListScreenExit` unchanged.
(b) "Add a co-owner": tap Add opens the email field with a Cancel row (Add row hidden while open).
(c) Invalid email: shipped "Enter a valid email address." reused.
Other string differences: spec says the removal confirmation is "design language 5.8"; the shipped wording is kept verbatim, but it is presented as an alert, not a dialog. Spec 4.1 says the subtitle uses NAME; `ListDetail` has only the display name, so "Tommy D.'s 2031 list" shows the display name as stored. The save-failure banner has no title line (spec says "same banner as Create"): it uses the shipped `MutationBanner` message with Retry and Dismiss. Spec 3.4's "Your changes are still here. Check your connection and try again." is not used on Edit.

## Not done or partial
- FRM-11 (422 archived, Fixture lane): no UI test; the mock offers no way to open Edit on a list that then answers 422. Missing: a mock list with `canEditList` true whose update throws `archivedReadOnly`. Not added.
- FRM-6 not-found is exercised through the mock's MEMBER_EMAIL_NOT_FOUND; the Fixture-lane variant is not written.
- A failed save banner (non-removal) has no UI test (no failing-update mock added).
- `E2EWriteListTests` skipped (no registration code); the FRM1-3 `create(name:)` helper change is therefore still unrun against the API.
- Not verified with VoiceOver, Dynamic Type at accessibility sizes, dark mode; no screenshot of the final form beyond the two diagnostic screenshots (header and fields looked right).
- The co-owner email field's Done: shared keyboard Done toolbar applies.
- Dirty state counts a typed (even invalid) email; a removal is not a form change.

## Gate 2 follow-up: file split (no behaviour change)
- `Features/Lists/Views/EditListView.swift` is now 252 lines (struct body about 228): state, body, action bar, Remove button with its alert, retry, save and removal. New `EditListView+Sections.swift` (305 lines): header, FIXED AFTER CREATION, DETAILS, WHO CAN SEE IT, co-owner card rows (row, Change, Add, email, Cancel) and the field bindings. Members the extension needs lost `private`; the action functions stay `private`. The three lines over 120 characters are wrapped (the `.disabled` condition became `canTapRemove`); no line in either file exceeds 120. Identifiers and strings are unchanged.
- Scan tests: `MembersChildrenViewScanTests.editListCode()` now reads `EditListView+Sections.swift` plus `EditListView.swift`, and the token, logging and queue scans cover both files. No assertion was weakened; `listsViewBindings` and the dialog-presence test still read `EditListView.swift` (the file that holds those parts).
- Raw output:
```
scripts/test.sh: --- tests: 7005 passed, 0 failed, 0 skipped ---
scripts/ui-test.sh Full --only EditListFormUITests --only CreateListFormUITests
run 1: pass, 18 passed, 0 failed, 0 skipped, 325s, exit 0 (Create list passes with the alert discard guard)
--- overall: pass ---
scripts/verify.sh: 242s total
=== verify: OK ===
```
