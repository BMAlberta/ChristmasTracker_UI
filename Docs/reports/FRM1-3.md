# FRM1-3: Create list

Branch `feat/frm1-forms`. Not committed, not pushed. Contract untouched (`contract/` not edited).

## What changed

New, `Features/Lists/ViewState/`:
- `CreateListNamePrefill.swift`: "NAME's YEAR Christmas List" / "My YEAR Christmas List"; follows recipient and year until `edited(to:)`; never overwritten after (also not when edited back to the same text or cleared).
- `CreateListFormState.swift`: `CreateListField`, `CreateListFormState` (action bar labels in spec 7.2 order, errors, `shownError(for:timing:)`, `firstFieldWithError`, `isDirty`, `makeInput()`, input caps 260 name and 560 theme), `CreateListYear`, `ListVisibility.formSummary`.
- `CreateListBanner.swift`: title + message + actions; `refreshesChildren(after:)`; `existingListId(in:)`.

Rewritten: `Features/Lists/Views/CreateListView.swift` on `FormScreen`, `FormActionBar`, `FormCloseCircle`, `formDiscardGuard`, `keyboardDoneToolbar`, `FormErrorTiming`, `FormCard`, `FormFieldRow`, `FormRadioRow`, `FormGroupLabel`. Green header (close circle, "New list", avatar of the chosen person, "Who's it for?" / "One list per person each year."), WHO IT'S FOR radio rows (You, then children with the persisted person hue; helper line with no children; shipped full-error state with Retry on a children failure), YEAR card (two 44pt circle buttons), DETAILS card, WHO CAN SEE IT (Private, Public). Sheet year comes from the `dateProvider` clock seam (was `Date()`).

Edited (production):
- `DesignSystem/Components/InlineErrorBannerState.swift`, `InlineErrorBanner.swift`: optional `title` (blank dropped, in equality and accessibility label "Error. TITLE. MESSAGE"), `InlineErrorBannerAction.openExistingList` ("Open the existing list"), `onOpenExistingList` closure. Existing initializers unchanged (title nil).
- `DesignSystem/Components/Forms/FormScreen.swift`: added an optional `header` so the green header scrolls edge to edge above the padded cards (existing init kept via `Header == EmptyView`). This touches an FRM1-1 component.
- `DesignSystem/Icons/AppIcons.swift`: `minus` (not in `all`).
- `Features/Children/ViewState/ChildrenViewState.swift`: `RecipientOption.subtitle`, `.firstName`; "For me" is now "You" ("Your own list" / "Your child").
- `Features/Lists/ViewState/ListViewState.swift`: `selectableVisibilities = [.private, .public]`.
- `Features/Dashboard/Views/DashboardView.swift` (OUTSIDE the epic's scoped list; one line): passes `onOpenExistingList: { selectedListId = $0 }` to `CreateListView`. This is the app's existing list-opening mechanism (the Dashboard's `navigationDestination(item:)`); no new route. The form calls it and dismisses itself.
- Mock support: `MockListRepository` (`failingCreates`, `rejectsDuplicateRecipientYear` which throws `duplicateRecipientYear(existingListId:)` with the existing list's id, `extraChildren`, `MockListData.secondChild` Dana), `MockFixture.createListErrors` (+ the two exhaustive switches in `MockFixture` and `MockDashboardData`).

UI tests (all run): `CreateListFormUITests` (FRM-1 with one child, FRM-1 with two children, FRM-2, FRM-3, FRM-4, FRM-5), page helper `CreateListScreen`, `UITestIdentifiers.CreateList`.

## Changes to test files (the test-writer's tests were otherwise untouched)
1. `CreateListFormUITests` FRM-5: the test looked for `staticTexts["Add a name for the list."]`. `FormFieldRow` hides the error line from the accessibility tree on purpose (spec 8: the error is part of the field's accessibility value), so XCUITest cannot see it. Changed to assert on `nameField.value` (the value is "text. error", or just the error when the text is empty). Same intent.
2. `CreateListFormUITests` FRM-1: `nameField.tap()` puts the caret in the middle of a long name ("Tommy's 2031 Christmas! List"); the page helper now taps at the right end (`focusNameAtEnd`, which also scrolls the field into view), `clearName` uses it, and `create(name:)` clears the prefilled name first (affects `E2EWriteListTests`, which was not run).
3. `SurfaceSourceScanTests.validationErrorTextUsesTheDestructiveToken`: dropped `CreateListView.swift` from the list (it no longer draws its own error text) and added the same assertion for `FormFieldErrorRow.swift`, which now draws it.
4. `MockFixtureTests` and `DashboardFixtureLaunchTests`: fixture count 26 to 27.
5. Header comment of `CreateListFormUITests` updated: FRM-3 and FRM-4 now run on the Mock lane via `createListErrors`.

## Commands and raw output
Attempts (stuck detector): 1) build ok; unit: 1 failure (stale `SurfaceSourceScanTests`, see 3). 2) 2 failures (fixture counts). 3) green. UI: run 1 two failures (caret in the middle; off-screen field), run 2 one (field below the first screen), run 3 green. Different signatures each time; no flaky suspects.

```
scripts/build.sh      -> ** BUILD SUCCEEDED **
scripts/test.sh
--- xcodebuild exit status: 0 ---
--- tests: 6955 passed, 0 failed, 0 skipped ---

scripts/ui-test.sh Full --only CreateListFormUITests
run 1: pass, 6 passed, 0 failed, 0 skipped, 138s, exit 0, bundle /tmp/ct-ui-results-Full-1796616960-1.xcresult
--- ui test plan Full: 1 run(s), 138s wall, workers 3, only CreateListFormUITests ---
--- overall: pass ---
--- result file: build/ui-test-results/37f12d8c1b-Full-20261206-231600.txt ---

scripts/verify.sh (after the last edit, which was the E2E helper)
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  11s  build
  15s  configuration check
 131s  unit tests
  54s  ui smoke
   7s  TrackerAPI package tests
   0s  import audit
  16s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 242s  total
=== verify: OK ===
```
Flake check (`--repeat 5`) was not run. Screenshot: not performed.

## Deviations
- Primary button is the shipped capsule, field value is the 16pt `body` role (carried from FRM1-1).
- Year button labels read "Previous year, currently 2031" / "Next year, currently 2031" (spec says "value in the label").
- Radio row labels come from `FormRadioRow` as "TITLE. SUBTITLE", so a child reads "Tommy D.. Your child" (double period when the shown name ends in a period). Not changed (FRM1-1 component).
- `selectableVisibilities` now has two entries and `EditListView` still uses it: an existing INVITE_ONLY or FRIENDS_ONLY list has no matching row on Edit until FRM1-4 (spec 4 / Q9 say that row must show, selected, until changed). Not touched here.
- After a successful create the form closes; it does not open the new list (spec 1 says it should). `ListService.createList` returns nothing and the previous behaviour was close only. Not done.

## Spec ambiguities, what I chose
1. 409 title for yourself: "You already have a 2026 list" (spec only has NAME).
2. Banner name is the recipient's first name as stored, "You" for yourself.
3. Non-409/404 failures: shipped `ListError` message and Retry only when `ListErrorPresentation.isRetryable`; only `.server` and `.network` use the spec text "Your changes are still here. Check your connection and try again." (rate limit and validation words carry the cause). 404 recipient and 409: Dismiss only (no Retry).
4. Text caps: name 260, theme 560 (spec gives 260 for the name only).
5. Dirty = recipient, name, theme, visibility or year differs from the initial state (a recipient change alone asks to discard).
6. Header avatar: gift icon on the brand-green tile for yourself, initial on the person hue for a child.
7. Banner buttons: Retry has id `createList.bannerRetry`, message `createList.banner`; "Open the existing list" has no identifier (found by its words).

## Not done or partial
- Spec 1 "the new list opens" after create: not done (see Deviations).
- FRM-3 message-only variant (409 without an id): unit tested only (`CreateListBannerTests`); the mock always supplies an id.
- FRM-4 asserts Retry succeeds (the form closes); it cannot inspect the request body, so "same request" is covered by `inputIsStable` (unit).
- 404 `RECIPIENT_NOT_FOUND` banner plus children refresh: unit tested (`refreshesChildren`), wired in the view, no UI test (no mock path).
- Not verified on device or with VoiceOver: the first-error announcement and focus move after a dimmed tap (focus move is tested in FRM-5), radio group semantics, Dynamic Type at accessibility sizes, dark mode. Nothing screenshot-checked.
- Keyboard Done is on the form, so it also appears for the name and theme fields (spec 5.2 says every field).
- `RecordPurchaseQuickForm` still has its own Done button (carried from FRM1-1).
- `E2EWriteListTests` not run (needs the instance).
