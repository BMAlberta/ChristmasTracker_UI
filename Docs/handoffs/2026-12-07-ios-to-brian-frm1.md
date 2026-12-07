# FRM1 handoff (iOS to Brian): Create list, Edit list, Add item, Edit item (spec 04)

Branch `feat/frm1-forms`. Not pushed. Reports: `Docs/reports/FRM1-1.md` to `FRM1-6.md`. Pack: `/tmp/frm1-pack` and `/tmp/frm1-pack.zip` (214 PNGs plus `INDEX.md`; /tmp only, not committed). Manifest and index: `Docs/reports/FRM1-6-manifests/manifest.json` and `index.md`.

## Contract issues found
None. No API change. `contract/` untouched; `existingListId` was already in the generated 409 type.

## What changed, per story
| Story | Commit | Summary |
|---|---|---|
| FRM1-1 shared form anatomy | 0855f94 | Action bar, close circle, discard guard, image row states, field primitives, keyboard Done, tokens |
| FRM1-2 existingListId | 37f12d8 | `ListError.duplicateRecipientYear(existingListId:)` read from the 409 body; unparseable 409 maps to nil |
| FRM1-3 Create list | c13422b | Recipient radio, name prefill, year buttons, Private/Public, 409 "Open the existing list", discard |
| FRM1-4 Edit list | 3dd6328 | Fixed rows, stored visibility row, co-owner card, action bar, alert confirmations |
| FRM1-5 Add and Edit item | f0257b3 | Three-way priority, description required, image row, purchase flow, discard |
| FRM1-6 copy audit, screenshots, handoff | not committed (staged by this story) | Four screenshot packs on a shared base, plan edits, this handoff, report fixes. No production code changed |

## For the API team
Nothing.

## PROGRAM.md section 9
FRM1 done on branch `feat/frm1-forms` (6 stories): Create list, Edit list, Add item and Edit item rebuilt on spec 04 with one shared form anatomy (action bar, discard guard, image row); existingListId on the 409; copy audit and a 214-frame screenshot pack (17 scenarios, 4 modes) delivered; FRM-24 findings (action bar over the focused field, clipped close circle) and 15 decisions await Brian.

## Copy audit (spec 12 item 13)
Each row was checked against current code, not the reports. "Same" means the built string equals the spec string. Nothing was decided: differences are listed only. Line numbers are in `ChristmasTracker/ChristmasTracker/`.

| Location | Spec string | Shipped / built string | Status |
|---|---|---|---|
| Features/Lists/ViewState/CreateListFormState.swift:78 | 3.3 "Add a name for the list." | same | same |
| CreateListFormState.swift:79 | 3.3 "Names can be up to 200 characters." | "Names can be up to \(nameLimit) characters." (limit 200, ListViewState.swift:133) | same |
| CreateListFormState.swift:83 | 3.3 "Keep this under 500 characters." | same (limit 500) | same |
| CreateListFormState.swift:50-55 | 7.2 "Add a name", "Shorten the name", "Shorten the theme", "Create list", "Creating list…" | same | same |
| Features/Lists/ViewState/CreateListBanner.swift:14 | 3.4 "Couldn't create the list" | same | same |
| CreateListBanner.swift:15 | 3.4 "Your changes are still here. Check your connection and try again." | same, but used only for `.server` and `.network`; other errors show the `ListError.userMessage` (FRM1-3 choice 3) | differs (scope of use) |
| CreateListBanner.swift:43 | 3.4 "NAME already has a 2026 list" | "NAME already has a YEAR list" (same); for yourself "You already have a YEAR list" | same; self form has no spec string |
| CreateListBanner.swift:16 | 3.4 "There can be only one list per person each year." | same | same |
| Features/Lists/Repositories/ListRespository.swift:75 | (409 message, spec uses the line above) | `ListError.duplicateRecipientYear.userMessage` "A list for this person and year already exists." (used wherever the Create banner is not) | differs (two strings for one error) |
| ListRespository.swift:73 | 3.4 404 "the shipped copy" | "That recipient could not be found." under title "Couldn't create the list" (CreateListBanner.swift:29-30) | same (reused) |
| DesignSystem/Components/InlineErrorBannerState.swift:29 | 3.4 "Open the existing list" | same | same |
| Features/Lists/Views/CreateListView.swift:146, :157 | 3.1 "New list", "Who's it for?" / "One list per person each year." | same | same |
| CreateListView.swift:206, :227 | 3.1 "Children you add in your profile can be chosen here."; 3.1 YEAR helper "One list per person each year" | same | same |
| DesignSystem/Components/InlineErrorBannerState.swift:24-25 and CreateListBanner.swift (actions `.retry`) | 3.4 "Retry" | Create, Edit list, Add item and Edit item show "Retry" (`.retry` / `usingRetryWording()`: EditListView.swift:212, :240; AddItemView+Sections.swift:37; EditItemView.swift:102). The default of the banner state is still "Try Again" (InlineErrorBannerState.swift:24) for every other screen | same on the four forms; differs elsewhere |
| Features/Lists/ViewState/EditListFormState.swift:81-88 | 7.2 "Add a name", "Shorten the name", "Shorten the theme", "Check the email", "No changes yet", "Save changes", "Saving…" | same | same |
| EditListFormState.swift:111-116 | 4 "same limits and errors as Create" | same texts | same |
| EditListFormState.swift:118 | 4.1/FRM-6 "the invalid-email message" (no string given) | "Enter a valid email address." (same words as Features/Lists/Views/AddMemberView.swift:46) | no spec string |
| ListRespository.swift:98 | 4.3 MEMBER_EMAIL_NOT_FOUND "the shipped ListError message" | "No account was found for that email address." on the email field (EditListFormState.swift:185) | same (reused) |
| Features/Lists/ViewState/CoOwnerViewState.swift:24, :30, :34 | 4.2 "Remove", "Remove NAME as co-owner?", "NAME will no longer be a co-owner of this list." | same words; shown as `.alert`, not a confirmation dialog | same words; presentation differs (decision 1) |
| Features/Lists/Views/EditListView+Sections.swift:181, :204, :223 | 4.1 "Co-owner", "Change", "Add a co-owner" | same ("Remove" at EditListView.swift:128) | same |
| EditListView+Sections.swift:26, :34, :43 | 4.1 "Edit list", subtitle "NAME's YEAR list", "Changes show for everyone" / "You can't change who it's for or the year." | same; NAME is the display name as stored, e.g. "Riley Sample's 2031 list" | same; NAME shown in full (spec examples use a first name) |
| EditListView.swift:212, :240 (MutationBanner.swift:14-20) | 4.3 save failed: "the same banner as Create" (title + message + Retry) | no title; message is the shipped `ListError.userMessage`; Retry and Dismiss | differs (no title, no "Your changes are still here..." line) |
| ListRespository.swift:77 | 4.3 422 CANNOT_EDIT_ARCHIVED_LIST: the sheet closes (no string) | "This list is archived and can't be edited." in the banner; sheet stays open (ListViewState.swift:226-232, `shouldLeaveScreen` false) | differs (behaviour; decision 2) |
| ListRespository.swift:71 | 4.3 404: the sheet closes (no string) | "That list could not be found." is the stored message; the sheet closes, the text is not shown | no shipped string shown |
| Features/Items/ViewState/ItemFormChecks.swift:23-26 | 5.2 "Add a name for the item.", "Names can be up to 200 characters.", "Add a short description so people know what to look for.", "Descriptions can be up to 2000 characters." | same | same (new, no shipped text existed) |
| ItemFormChecks.swift:28 | 5.2 "Enter what you paid so the purchase can be recorded." | same | same |
| Features/Items/Repositories/ItemRepository.swift:54 (used by ItemFormChecks.swift:99 for all three price cases) | 5.2 "Enter an amount like 24.99, with up to two decimals." (not a number, too many decimals) and "Enter an amount under $1,000,000." (too large) | "Enter a price from 0 to 999,999.99 with at most two decimals." for all three | differs (one message vs two; decision 3) |
| Features/Purchases/ViewState/RecordPurchaseQuickCopy.swift:27-28 | same two spec price strings | "Enter an amount like 24.99" and "Enter an amount under $1,000,000" (no trailing period, no "with up to two decimals") in the quick record sheet | differs (a third wording exists in the app; the spec text matches it only in part) |
| Features/Items/ViewState/ItemFormValidation.swift:18 | 5.2 "Enter a web address that starts with http:// or https://." | same | same |
| ItemFormValidation.swift:19 | 5.2 "The image address must start with https://." | same | same |
| Features/Items/ViewState/ItemFormHeader.swift:30-32 | 5.1 "What would you like to add?" / "Name and description are all it needs." | same | same |
| ItemFormHeader.swift:23-26 | 5.1 "Add a surprise gift" / "Other family members can see it." and chip "Surprise · NAME won't see this" | same | same |
| ItemFormValidation.swift:17 | 5.1 says the chip is "the shipped `ItemFormCopy.offListSentence` plus the name" | `offListSentence` is "This item will be hidden from the recipient." (still defined, no longer shown); the chip is a different sentence | differs (spec contradicts itself) |
| ItemFormHeader.swift:39-41 | 5.1 "Update the details" / "Only the fields you change are saved." | same | same |
| ItemFormHeaderView.swift:15, EditItemView.swift:88 (`subtitle: nil`) | 5.1 subtitle is the list's title on Add and Edit | Add shows it; Edit shows none | differs (missing, decision 5) |
| Features/Items/Components/OffListPurchaseToggleSection.swift:22, :25 | 6 "I already bought this" / "Others will see it's taken, so nobody buys it twice." | same | same |
| OffListPurchaseToggleSection.swift:32, :38 | not in spec | hint "Opens the purchase form after you add the item" and footer "You'll review the purchase next. It needs a price." (second line while on) | shipped extra (decision 4) |
| Features/Items/ViewState/AddItemFormState.swift:64, :70, :73, :94-102 | 6 "PRICE PAID, EACH", "Enter the price to record the purchase.", "Records 2 × $24.99, $49.98 in total.", "Add and record purchase", "Add surprise gift", "Add item", "Enter the price you paid", "Adding item…" | same ("$" literal) | same |
| Features/Items/ViewState/ItemFormChecks.swift:114-122 | 7.2 "Add a name", "Add a description", "Fix the link", "Fix the price", "Shorten the text" | same | same |
| Features/Items/ViewState/EditItemFormState.swift:65-67 | 7.2 "No changes yet", "Save changes", "Saving…" | same | same |
| Features/Items/Components/ItemImageStatusState.swift:36-55 | 7.3 "Looking for a picture…", "You can keep going while we look.", "Found a picture", "From HOST.", "Using your image link.", "No picture", "We couldn't find one on that page. The item still saves.", "Add a link and we'll look for one." | same | same |
| ItemImageStatusState.swift:47, :74-76 | 7.3 "From HOST." host only | host lower-cased, `www.` and port kept (shown "www.example.com" when the link has www) | differs in form (decision 8) |
| ItemFormValidation.swift:20 | 7.3 row text "Looking for a picture…" | `lookingForImage` "Looking for a product image" still used on the Find a picture spinner (ItemAddImageButton) | differs (two strings coexist) |
| ItemFormValidation.swift:21-23, :26-27; ItemAddImageButton.swift:26, :38, :41 | 7.3 "Find a picture" | "Find a picture"; hint "Looks for a picture on the product page." and failure "Couldn't find an image for this link." are the shipped ones; `addImageTitle` "Add image" kept but not shown | same title; hint and failure have no spec string |
| Features/Items/ViewState/PriorityBand.swift:18, :29, :34 | 5.4 "High is 1 to 3, Medium 4 to 6, Low 7 to 10.", "Low (8)", "Medium priority, 4" | same | same |
| ItemFormValidation.swift:25 | 6 "Item added. Record the purchase from the item any time." | same | same |
| Features/Items/Components/ItemFormFields.swift:91 | 5.1 "character count when under 300 left" (no words) | "N characters left" | no spec string |
| ItemFormFields.swift:59, :84, :109; ItemLinksSection.swift:50, :83 | 5.1 labels NAME, DESCRIPTION, PRICE, EACH, LINK (optional) | placeholders kept: "Item Name", "Description", "Price (optional)", "URL (optional)", "Image URL (optional)"; labels "Name", "Description", "Link (optional)", "Image link (optional)" (not caps; only the price label is caps) | differs (labels not caps; the price placeholder says "optional" while the label says "PRICE PAID, EACH"; see screenshots) |
| ItemRepository.swift:47-68 (save failure banner message on Add/Edit item) | 5.3 "inline banner with Retry and Dismiss" (no text) | the shipped `ItemError.userMessage`, no title, not the Create text | no spec string |
| ItemRepository.swift:49 | 5.3 "not found means the item is gone and the sheet closes" | "This item no longer exists." (not shown; sheet closes) | no shipped string shown |

Counts are not given on purpose: read the Status column.

## Screenshots
Pack: `/tmp/frm1-pack` (zip `/tmp/frm1-pack.zip`), 214 PNGs, 17 scenarios x 4 modes (light, dark, accessibility5, accessibility5-dark), person hues seeded by `-uiTestResetState`. Run: `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only CreateListScreenshotPackUITests --only EditListScreenshotPackUITests --only AddItemScreenshotPackUITests --only EditItemScreenshotPackUITests`: 15 passed, 0 failed, 806s, bundle `/tmp/ct-ui-results-Screenshots-1796662071-1.xcresult`. Names `<createList|editList|addItem|editItem>-<scenario>-<mode>-<nn>`; `-kb` is a frame with the keyboard up (ln1 and in3). Nothing is missing: every scenario was reachable.

| Scenario | Spec | Fixture / list | Frames per mode (light, dark, a5, a5-dark) |
|---|---|---|---|
| ln1 | FRM-1 | `createListErrors` (Tommy and Dana), Tommy chosen | 3, 4, 6, 7 (each includes `-kb`) |
| ln2 | FRM-2 | `emptyLists` | 2, 2, 5, 5 |
| ln3 | FRM-3 | `createListErrors`, Tommy, create: the 409 banner | 2, 2, 7, 7 |
| ln4 | FRM-4 | `createListErrors`, Dana, create: the failure banner | 2, 2, 7, 7 |
| le1 | FRM-7 | `listMembers`, `mock-list-shared` | 2, 2, 6, 6 |
| le2 | FRM-8 | `standard`, `mock-list-child` | 2, 2, 6, 6 |
| le3 | FRM-9 | `allListScenarios`, `mock-list-coowner` | 2, 2, 6, 6 |
| in1 | FRM-12 | `standard`, `mock-list-child` | 2, 2, 4, 4 |
| in2 | FRM-13 | `standard`, `mock-list-self` | 2, 2, 4, 4 |
| in3 | FRM-14 | `standard`, `mock-list-member` | 3, 3, 7, 7 (each includes `-kb`, decimal pad) |
| in4 | FRM-15 | member list, 2 x 40: the Record purchase sheet prefilled | 2, 2, 3, 3 |
| in5 | FRM-16 | member list, sheet cancelled: the toast (one frame, taken as soon as the toast exists) | 1, 1, 1, 1 |
| in6 | FRM-17 | `itemFormErrors`, `mock-list-child`: the failure banner | 2, 2, 5, 5 |
| ie1 | FRM-21 | `listScenarios`, Blue Mug (priority 4) | 2, 2, 4, 4 |
| ie2 | FRM-22 | `standard`, `mock-item-member-3` | 2, 2, 4, 4 |

(le-case with no co-owner = le2; ie2 own surprise = `mock-item-member-3`.) Full file names per scenario and mode: `Docs/reports/FRM1-6-manifests/index.md`.

Frames I opened (24): createList ln1 light 01, light kb, a5 light 01, a5 light 05, a5-dark kb; ln3 dark 01; editList le1 light 01, a5-dark 04, le3 light 02; addItem in3 light 01, light kb, in4 dark 01, in5 dark 01, in6 a5 light 01; editItem ie1 a5-dark 03. Frames I did NOT open: every other frame of the 214, including all in1, in2, ln2, ln4, le2, ie2, ie1 light and dark, and the dark/a5 frames of ln3, le3, in3, in6. FRM-24 is therefore only partly checked.

### Visual defects seen (FRM-24; reported, not fixed)
1. **Action bar over the focused field, keyboard up (light, ln1-kb; in3-kb).** The pinned Create list / "Add a name" button sits about 100pt above the "Done" pill with page content showing between them, and it covers the lower half of the field being typed in (the name "Tommy's 2031 Christmas List" is cut through its middle). The bar is not docked to the keyboard.
2. **Close circle clipped at accessibility5 (createList-ln1-accessibility5-01).** The circle is cut by the top of the sheet; in addItem-in6-accessibility5-01 it is whole. Inconsistent.
3. **Name field at accessibility5-dark with focus (ln1-kb):** a single-line field showing "Tommy's 2031 |C", the rest clipped at the right edge (it scrolls horizontally, so the value is not readable). The Name field is single line at that size.
4. **Add item price field wording:** with the purchase on, the label reads "PRICE PAID, EACH" (caps) but the placeholder reads "Price (optional)". The Name, Description and Link labels are not caps while the price label is; spec 7.1 asks for caps labels.
5. **Edit list (le1, a5-dark 04):** the group label "WHO CAN SEE IT" wraps to two lines next to a 44pt tile above it (tile stacked over the label at a5). Not a defect against spec 8 (no mid-word break), noted for completeness.
6. **in5 dark:** the toast covers part of the list rows and the floating tab "home" circle shows behind it (list detail, not the form).
7. **in4 dark:** the Record purchase sheet is the shipped, un-restyled form (own Cancel / title bar, unlabeled "80.00" cost field, "Requested: 2 / Expected price: $40.00"); not on spec 04's anatomy (known: out of scope).

Looked at and fine: no truncation or mid-word breaks in the frames I opened; header sentences, chip ("Surprise · Jordan Sample won't see this"), banner buttons (Open the existing list, Dismiss; dark and light), radio selected state in dark, fixed rows with lock icons, the co-owner row without buttons (le3), Medium (5) / Medium (4) priority line, and the button at the end of the scroll with padding at accessibility5 (ln1 a5 05). Done is visible above the keyboard in all three keyboard frames I opened (ln1 light, ln1 a5-dark, in3 light) but it is a pill with no bar behind it.

## Decisions awaiting Brian
1. **Discard prompt as `.alert`** instead of `confirmationDialog` (design language 5.8). On iOS 27.2 a dialog rendered as a popover with no Cancel; the Edit list removal confirmation and the shared discard guard are alerts (FRM1-4).
2. **422 CANNOT_EDIT_ARCHIVED_LIST:** spec 4.3 closes the sheet; shipped `ListScreenExit` keeps it open with the banner ("This list is archived and can't be edited.").
3. **Price error copy:** one shipped message for all three cases (spec has two); a third wording exists in the quick record sheet.
4. **Purchase row footer clutter:** the spec subtitle, the shipped footer ("You'll review the purchase next. It needs a price.") and the summary line overlap; the shipped hint also stays.
5. **Edit item has no list-title subtitle** (Item detail carries only capabilities).
6. **Emptied stored price trap:** clearing a stored price alone reads "No changes yet" and does not ask to discard (the server cannot clear a price).
7. **Created list does not open afterwards** (spec 1): `createList` returns nothing, so the form only closes. Needs a repository and service change.
8. **Image host display:** "From HOST." shows the host lower-cased with `www.` and port kept.
9. **Close circle ignored while saving** (spec 7.4 only says swipe is disabled).
10. **Primary button:** capsule (shipped, pinned by `ButtonChromeScanTests`) vs radius 18 (spec, design language 5.6).
11. **Field value 16pt** (`body` role) vs 17pt (spec 7.1).
12. **Form card radius 20** (hand-built `FormCard`) vs `appCard()` 12.
13. **Muted text on the selected radio tint** uses the text colour (muted is 4.39:1 on the 12% tint in light).
14. **Manage purchase is a pushed screen** with a substituted back button (`form.backButton`) instead of a close circle; `RecordPurchaseQuickForm` still has its own Done toolbar button.
15. **Identifiers added beyond spec section 10** (for example `createList.banner`, `createList.bannerRetry`, `editList.bannerDismiss`, `editList.subtitle`, `item.findPicture`, `form.backButton`, `item.add.bannerRetry`, `item.edit.bannerRetry`); "Open the existing list" has no identifier.
16. (From the screenshots) the FRM-24 defects above, in particular the action bar over the focused field and the clipped close circle.
17. (Copy) the Edit list save-failed banner has no title and not the Create text; the 409 and generic messages exist in two wordings (CreateListBanner vs `ListError.userMessage`); Edit list subtitle shows the full display name.

## Accepted out-of-scope edits
- `Features/Dashboard/Views/DashboardView.swift` (FRM1-3, one line: `onOpenExistingList`).
- `Features/Lists/Views/ListDetailView+Sheets.swift` (FRM1-5: `recipientName`, `listTitle`, `onPurchaseCancelled` toast).
- `DesignSystem/Components/Forms/FormScreen.swift` header slot (FRM1-3), `FormDiscardGuard.swift` alert (FRM1-4), `InlineErrorBanner*` title and open-existing action (FRM1-3).
- FRM1-6: `Screenshots.xctestplan` and `Full.xctestplan` (four new pack classes), the four pack files plus `FormsScreenshotPackCase.swift` in `ChristmasTrackerUITests/`, `Docs/process/ui-test-conventions.md` (class count and pack notes).

## Not verified
- VoiceOver (error announcement on blur, focus move after a dimmed tap, radio groups, chip and sentence, segmented control speech).
- FRM-24 beyond the frames I opened (accessibility audit not run on the forms); 190 of 214 frames were not opened.
- E2E lane skipped (no registration code; `E2EWriteListTests` never ran against the changed `create(name:)` helper).
- FRM-11 (422 on an archived list) has no test (no mock path).
- Fixture lane is reserved; FRM-3, FRM-4 and FRM-17 ran on the Mock lane with the new fixtures.
- Flake check (`--repeat 5`) not run for the form tests or the packs.

## Working tree
`Docs/design/ios-spec-04-forms.md` (untracked) and the other design doc edits (`ios-design-language.md`, `ios-spec-01-dashboard.md`, `ios-spec-02-list-detail.md`, `review-polish1-2026-12-05.md`) are uncommitted in the working tree and are not staged. `.claude/settings.json` and `.claude/settings.local.json.back` were also left alone.
