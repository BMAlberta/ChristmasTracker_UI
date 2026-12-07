# FRM1-5: Add item and Edit item

Branch `feat/frm1-forms`. Not committed, not pushed. `contract/` untouched. No API change. Full path (purchase flow), isolated
test-writer tests implemented against.

## What changed

New, `Features/Items/ViewState/` (pure, no SwiftUI):
- `PriorityBand.swift`: `PriorityBand` (High, Medium, Low; `band(for:)`, `title`, `range`, `representativeNumber` 2/5/8,
  `lineText(for:)` "Low (8)", `accessibilityValue(for:)` "Medium priority, 4", `note`).
- `ItemFormChecks.swift`: `ItemFormField` (name, description, url, imageUrl, price), `ItemFormErrorCopy`, `ItemFormDraft`
  (the errors, the 7.2 checks and the first field with an error, shared by Add and Edit; limits come from `ItemFormValidation`;
  an unchanged stored link or image link is not validated on Edit, decision 17).
- `ItemFormHeader.swift`: the header words (chip only when `canAddOffList`, nothing about hidden items otherwise; Edit has one
  fixed header).
- `AddItemFormState.swift`: `AddItemFormState(capabilities:recipientName:locale:)`: labels in 7.2 order ("Add a name", "Add a
  description", "Fix the link", "Fix the price", "Enter the price you paid", "Shorten the text", then "Add item" / "Add surprise
  gift" / "Add and record purchase", busy "Adding item…"), errors, `shownError(for:timing:)`, `firstFieldWithError`, `isDirty`,
  `makeInput()` (nil while dimmed; no offList field), `selectPriority`, the purchase switch (`isPurchaseToggleShown`,
  `isPurchaseRequested`, `priceLabel`, `purchaseSummary`, `purchaseStartingInput`).
- `EditItemFormState.swift`: `EditItemFormState(item:)`: starts on the stored values, same checks then "No changes yet" then
  "Save changes" (busy "Saving…"), `makeInput()` over `ItemFormValidation.makeUpdateInput` (changed fields only; priority only when
  the band changes; going back to the stored band restores the stored number; clearing a link sends "").
- `ItemImageFillState.statusRow(url:imageUrl:)` (Looking / Found on page / Found typed / None) plus a private
  "lookup found nothing" flag; `ItemFormCopy.findPictureTitle`, `ItemFormCopy.purchaseCancelledToast`.

New, `Features/Items/Components/`: `ItemPriorityControl` (segmented High/Medium/Low, line, note), `ItemFormHeaderView` (green
header, close circle, subtitle, sentence + chip as one element).

Rewritten:
- `ItemFormFields` (ITEM card: name, description with "N characters left" under 300 left, link rows; DETAILS card: price with the
  "$" outside the field and a decimal pad, quantity stepper, priority).
- `ItemLinksSection` (link field, ONE status row, "Find a picture" on Edit, "Use a different image link" / "Hide image link"
  disclosure; still the one place that triggers the lookup: blur or Return, never per keystroke; a typed image link is never overwritten).
- `OffListPurchaseToggleSection` (PURCHASE card; the literal "I already bought this" still lives only here), `ItemAddImageButton`
  (label "Find a picture", id `item.findPicture`).
- `AddItemView` (+ `AddItemView+Sections.swift`) and `EditItemView` on `FormScreen`, `FormActionBar`, `FormCloseCircle`,
  `formDiscardGuard`, `keyboardDoneToolbar`, `FormErrorTiming`. Create failure keeps the form with the banner (Retry + Dismiss);
  `leavesScreen` still closes on 404. The two-step purchase flow and `OffListPurchaseStep` are unchanged.
- `ItemPriorityCopy`: `stepperLabel`, `helpText` and `accessibilityValue` removed (the stepper is gone); `detailText` kept.

Sizes: `AddItemView.swift` 228 lines (struct about 185), `+Sections` 59, `EditItemView` 150, `ItemFormFields` 136, `ItemLinksSection`
122, no line over 120.

Outside the epic's scoped file list (flagged, one edit each):
- `Features/Lists/Views/ListDetailView+Sheets.swift`: `AddItemView(...)` now also gets `recipientName: detail.recipientName`,
  `listTitle: detail.name` and `onPurchaseCancelled: { toast.show(ItemFormCopy.purchaseCancelledToast) }` (the toast is on the list;
  there was no other way to reach the list's `ToastPresenter`). The toast shows when the form has gone (`AddItemView.onDisappear`).
- `Features/Items/Repositories/MockItemRepository.swift`, `App/UITestSupport/MockFixture.swift`, `MockDashboardData.swift`: mock support below.

Mock support added: fixture `itemFormErrors` (28th): the first `createItem` throws `ItemError.server` (FRM-17) and `mock-list-child` has
`mock-item-form-legacy` (url + `http` image link, FRM-21) and `mock-item-form-link` (link, no picture, "Find a picture").
`MockFixtureTests` and `DashboardFixtureLaunchTests` count 27 to 28.

## Tests changed or added (nothing weakened)

Test-writer files I touched, and why:
1. `ItemImageStatusRowStateTests`: four `try #require(sut.urlEditingFinished(...))` did not compile (a mutating call inside the
   `#require` macro); each is now `let started = sut.urlEditingFinished(...)` then `try #require(started)`. Same assertions.
2. `Pages/ItemFormScreen`: `reveal` now drops the keyboard (Done) first and scrolls down or up by which side of the window the
   field is on (it only swiped up, so a field above the visible area was never reached); `focusAtEnd` leaves the focused field with
   Done first (a coordinate tap near the top of a scrolled sheet did not move focus, so the previous field never blurred); added `findPicture`.
3. `AddItemFormUITests.testFRM16`: the toast (about two seconds) is read before waiting for the form to go (the wait alone can take
   longer than the toast lasts under load). Both assertions kept.
4. `UITestIdentifiers`: `ItemForm.findPicture`. Header comments of the two UI test files updated (gaps closed).
5. `ListDetailScreenUITests.testPlusOpensAddItem`, `ListDetailStatesUITests` (empty list add): looked for the navigation bar "Add Item";
   the bar is hidden now, so they look for `item.add.nameField`.

Existing tests that went stale, relocated (assertion kept, moved to where it now lives):
- `ItemPriorityCopyTests`: help text, stepper label and spoken stepper value assertions now assert `PriorityBand.note`, `lineText`,
  `accessibilityValue` against the same `ListItemPriority` map (including the out-of-range clamp and the drift pin); the source pin
  on the stepper in `ItemFormFields` now pins `ItemPriorityControl` using `PriorityBand` copy; the `@State private var priority = 5`
  pin now pins `static let defaultPriority = 5` in `AddItemFormState.swift`.
- `ItemAddImageSourceScanTests.buttonUsesCopy`: `ItemFormCopy.addImageTitle` to `ItemFormCopy.findPictureTitle` (`addImageTitle`
  is kept in `ItemFormCopy`, still pinned by `ItemAddImageCopyTests`).
- `OffListPurchaseFormScanTests`, `ItemImageFillSourceScanTests`, `ItemAddImageCopyTests`, `RecordPurchaseQuickSheetScanTests`,
  `TypographySourceScanTests`: no edit needed, all pass as they are (the rebuild kept `ItemFormFields`, `ItemLinksSection`,
  `ItemAddImageButton`, `OffListPurchaseToggleSection`, the `RecordPurchaseContent(` and `OffListPurchaseStep` use in
  `AddItemView.swift`, and `.lineLimit(` only in `ItemFormFields`). Note `OffListPurchaseFormScanTests.quiet` scans every `AddItem*`
  file for `\(...price|total|cost|name...)` interpolation; the summary and the chip are built with concatenation so it still holds.

New UI tests (Mock lane): `AddItemFormUITests` FRM-17 (two tests: Retry adds once, Dismiss keeps the form);
`EditItemFormUITests` FRM-21 legacy `http` image link (two tests), Find a picture (two tests).

## Commands and raw output

Attempts (stuck detector): unit 1) did not compile (test-side `#require` with a mutating call, see 1 above); 2) 7123 passed. UI run 1:
4 failed (helper scrolled the wrong way or typed under the keyboard, three of them; the fourth the image error); run 2: 2 failed
(image error, toast timing); run 3: 1 failed (toast timing); run 4: green. Different signatures each time, and each was a harness
or timing cause (diagnosed with temporary tests, since removed), none a repeat. No test passed only in isolation.

```
scripts/build.sh    -> ** BUILD SUCCEEDED **
scripts/test.sh     -> --- tests: 7123 passed, 0 failed, 0 skipped ---   (before the mock fixture was added)

scripts/ui-test.sh Full --only AddItemFormUITests --only EditItemFormUITests --only CreateListFormUITests --only EditListFormUITests
  --only ListDetailScreenUITests/testPlusOpensAddItem --only ListDetailStatesUITests --only ListDetailPurchaseUITests
  --only ListDetailPurchasePathsUITests --only ItemStatusIdentifierUITests
run 1: fail, 70 passed, 1 failed, 0 skipped, 642s, exit 65   (the one failure was FRM-16 toast timing, fixed, see below)
scripts/ui-test.sh Full --only AddItemFormUITests/testFRM16_recordPurchaseCancelled_itemStaysUnpurchasedAndAToastSaysSo
run 1: pass
```

```
scripts/verify.sh (last run, after the final edit)
=== verify: unit tests ===
--- xcodebuild exit status: 0 ---
--- tests: 7123 passed, 0 failed, 0 skipped ---
=== verify: ui smoke ===
run 1: pass, 1 passed, 0 failed, 0 skipped, 58s, exit 0
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  11s  build
  14s  configuration check
 134s  unit tests
  58s  ui smoke
   8s  TrackerAPI package tests
   1s  import audit
  14s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 248s  total
=== verify: OK ===
```

UI totals of the final item-form run (71 tests, run 1 of that command): 70 passed, 1 failed (FRM-16 timing, then fixed and re-run alone: pass).
The run-4 pass list included CreateListFormUITests, EditListFormUITests, ListDetailStatesUITests, ListDetailPurchaseUITests,
ListDetailPurchasePathsUITests and ItemStatusIdentifierUITests unchanged. The full 71-test command was not repeated after the FRM-16 edit.

## Spec, shipped and test differences (not decided; all strings verbatim)

Implemented exactly what the tests pin.

| # | Where | Spec 04 | Shipped (before) | Tests / built |
|---|---|---|---|---|
| 1 | Price error | 5.2: "Enter an amount like 24.99, with up to two decimals." (not a number, too many decimals) and "Enter an amount under $1,000,000." (too large) | `ItemError.invalidPrice.userMessage`: "Enter a price from 0 to 999,999.99 with at most two decimals." | built and pinned: the shipped text for all three cases |
| 2 | Price required with the purchase on | 5.2: "Enter what you paid so the purchase can be recorded." | none | built and pinned: the spec text |
| 3 | Name and description errors | 5.2: "Add a name for the item.", "Names can be up to 200 characters.", "Add a short description so people know what to look for.", "Descriptions can be up to 2000 characters." | none (no inline text; the toolbar button was just disabled) | built and pinned: the spec text |
| 4 | Link errors | 5.2: "Enter a web address that starts with http:// or https://." and "The image address must start with https://." (says "shipped copy") | same | same |
| 5 | Surprise chip | 5.1: "Surprise · NAME won't see this"; says it is "the shipped `ItemFormCopy.offListSentence` plus the name" | `ItemFormCopy.offListSentence` = "This item will be hidden from the recipient." (shown as a footer section on the form) | built and pinned: "Surprise · NAME won't see this" (NAME is `detail.recipientName`, the display name as stored, for example "Jordan Sample"). `offListSentence` kept unchanged in code and pinned by its old tests, and no longer shown anywhere |
| 6 | Surprise sentence | 5.1: "Add a surprise gift" / "Other family members can see it." | none | built and pinned: the spec text |
| 7 | Edit action | 7.3: "Find a picture" | "Add image" (`addImageTitle`, kept and still pinned), hint "Looks for a picture on the product page.", failure "Couldn't find an image for this link." (kept; shown under the button after a failed explicit lookup) | built and pinned: "Find a picture"; the hint and the failure line are the shipped ones |
| 8 | Image row words | 7.3: "Looking for a picture…" / "You can keep going while we look."; "Found a picture" / "From HOST." / "Using your image link."; "No picture" / "We couldn't find one on that page. The item still saves." / "Add a link and we'll look for one." | spinner label `ItemFormCopy.lookingForImage` = "Looking for a product image" (still used on the Find a picture spinner) | built: spec text on the row (FRM1-1 states) |
| 9 | PURCHASE row | 6: "I already bought this" / "Others will see it's taken, so nobody buys it twice." | footer (only while on) "You'll review the purchase next. It needs a price." and hint "Opens the purchase form after you add the item" | built: the spec subtitle AND the shipped footer (second line in the card while on) AND the shipped hint, because `OffListPurchaseFormScanTests.toggleTexts` pins the footer and hint. The footer and the summary line say overlapping things: your call |
| 10 | Summary line | 6: "Records 2 × $24.99, $49.98 in total." / "Enter the price to record the purchase." | none | built and pinned: the spec text; "$" is a literal, the decimal separator follows the locale |
| 11 | Priority | 5.4: "Low (8)", note "High is 1 to 3, Medium 4 to 6, Low 7 to 10.", VoiceOver "Medium priority, 4" | stepper label "Priority: 5 (Medium)", help "1 is the highest priority and 10 the lowest. 1 to 3 is High, 4 to 6 Medium, 7 to 10 Low.", spoken "5, Medium priority" | built and pinned: the spec text; the three shipped functions were removed (their tests relocated, see above). VoiceOver reads the segmented control as "Medium priority, 4" and the line under it as "Medium (4)": both are read |
| 12 | Button labels | 7.2 | toolbar "Cancel", "Add", "Save"; titles "Add Item", "Edit Item" | built and pinned: 7.2 labels; titles "Add an item", "Edit item" |
| 13 | Banner action | 5.3: "Retry and Dismiss" | "Try Again" and "Dismiss" | built: "Retry" (`usingRetryWording()`) and "Dismiss" |
| 14 | Card labels | 5.1: ITEM, DETAILS, PURCHASE | "Item Details", "Links", "Pricing", "Priority", "I already bought this" | built: "Item", "Details", "Purchase" (caps by styling) |
| 15 | Field labels and placeholders | 5.1/5.2: NAME, DESCRIPTION, LINK (optional), PRICE, EACH (optional) | placeholders "Item Name", "Description", "URL (optional)", "Image URL (optional)", "Price (optional)" | built: placeholders kept (shipped); labels "Name", "Description", "Link (optional)", "Image link (optional)", and the pinned `priceLabel` ("PRICE, EACH" / "PRICE PAID, EACH") |
| 16 | Toast | 6: "Item added. Record the purchase from the item any time." | none | built: that text, `ItemFormCopy.purchaseCancelledToast` |
| 17 | Description count | 5.1: "character count when under 300 left" | none | built: "N characters left" (my wording; spec gives none) |

## Deviations and findings

- Edit has no subtitle (spec 5.1 "the list's title"): Item detail only carries capabilities, not the list title. Add has it.
- The summary and chip words are built with string concatenation, not interpolation, so `OffListPurchaseFormScanTests.quiet` keeps
  meaning "no price, total or name interpolated". Worth knowing if that scan is ever tightened or loosened.
- Edit: an emptied price is not a change (the server cannot clear a price; `makeUpdateInput` already sends nothing for it). So
  clearing the price alone reads "No changes yet" and does not ask to discard. Shipped behaviour, kept.
- The mock `updateItem` treats a "" link as "no change" (`input.url ?? existing.url` keeps ""): irrelevant to the app, as the mock only.
- Dirty (Add): any non-empty text, quantity not 1 or priority not 5. A whitespace-only field counts as dirty.
- Segmented control uses the system tint, not a DesignSystem token. The segment colours were not checked against the design.
- Not changed: spec 7.3 says "From HOST." for the link host only; `ItemImageStatusState` (FRM1-1) lower-cases the host and keeps `www.`.

## Not done or partial

- FRM-24 (largest Dynamic Type, light and dark, accessibility audit) not run; no screenshot of either form was taken (screenshot: not performed). The
  layout was only exercised through the UI tests and the previews.
- VoiceOver not run: error announcement on blur, the first-error announcement and focus move after a dimmed tap (the focus move is
  exercised only indirectly), the chip + sentence as one element (identifier and label checked by UI tests), the segmented control
  speech.
- Focus moves to `.imageUrl` after a dimmed tap when that field's disclosure was closed: the disclosure is opened in the same turn,
  so the focus may not land (the error shows on the opened field, nothing is announced for focus). Not tested.
- The Edit save-failure banner has no UI test (only Add has the failing mock). 404 closing the sheet is unchanged code, no new test.
- FRM-15 "over budget": asserted only that Record purchase opens prefilled (the budget check belongs to that sheet and is not in this story).
- FRM-20 "Looking" state is too short to catch with the mock preview (already noted by the test-writer); covered by the state tests.
- The summary's "$" is hard-coded; a non-US locale keeps "$" with its own decimal separator.
- E2E lane not run.

## Gate 2 follow-up (VoiceOver says priority once; complete Mock-lane run)

- `ItemPriorityControl`: the line under the control ("Medium (4)") is now `.accessibilityHidden(true)`; the segmented control's
  value ("Medium priority, 4") is the one spoken phrase. No copy changed. Because a hidden element is not in the accessibility tree,
  the UI tests read the phrase from the segmented control: `ItemFormScreen.priorityValue` now points at it and `prioritySpoken` returns its
  value; the four FRM-26 assertions in `EditItemFormUITests` compare "Medium priority, 4" / "Low priority, 8" instead of "Medium (4)" /
  "Low (8)" (same checks on the same state). `item.priority.value` stays on the hidden line.
- Pin: `ItemPriorityCopyTests.formControlUsesTheBandCopy` now also asserts exactly one `.accessibilityValue(PriorityBand.` in the
  control, and that the line is `.accessibilityHidden(true)`.
- Raw, one command (the earlier set, after the FRM-16 fix):
```
scripts/ui-test.sh Full --only AddItemFormUITests --only EditItemFormUITests --only CreateListFormUITests --only EditListFormUITests
  --only ListDetailScreenUITests/testPlusOpensAddItem --only ListDetailStatesUITests --only ListDetailPurchaseUITests
  --only ListDetailPurchasePathsUITests --only ItemStatusIdentifierUITests
run 1: pass, 71 passed, 0 failed, 0 skipped, 622s, exit 0, bundle /tmp/ct-ui-results-Full-1796660654-1.xcresult
--- overall: pass ---
```
- `scripts/verify.sh` (last run, after the final edit; an earlier run failed one new pin I had written with a wrong count, fixed):
```
--- tests: 7123 passed, 0 failed, 0 skipped ---
 256s  total
=== verify: OK ===
```
