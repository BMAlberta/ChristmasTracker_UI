# iOS spec 04: Create and edit forms (Create list, Edit list, Add item, Edit item)

Status: v1.1, 2026-12-06, from the design chat. Brian's answers of 2026-12-06 are applied (section 12); the limits, the co-owner removal copy and the visibility rows were checked against the code (`ListFormValidation`, `CoOwnerViewState`, `EditItemView`). Prototype: artifact `acb88f87-3044-493b-98dd-368ca884eb09`, "Christmas Tracker · Create and edit forms" (scenario IDs below match its scenario switcher where they exist). Shared values (type, colour, radii, buttons, sheets, fields) are in `Docs/design/ios-design-language.md` and are not repeated here. Decisions that apply to every screen (the action bar, the keyboard Done button, primary button padding at accessibility sizes, the Retry label) come from specs 01 and 02 and are restated only where a form needs them.

This spec was written against the code as shipped (`CreateListView`, `EditListView`, `AddItemView`, `EditItemView`, `ItemFormFields`, `ItemLinksSection`, `ItemFormValidation`, `OffListPurchaseToggleSection`, `ItemPriorityCopy`) and the prototype. Where the two disagree, section 2 says which one wins and why. The iOS orchestrator turns this into packages; nothing here changes the API or the capability model. Decisions and the few remaining questions are in section 12.

Out of scope here: Add child and the profile and account forms (Profile spec), the budget editor (Stats and Budgets spec), the Record purchase and Manage purchase sheets (spec 02 and spec 03), and Add member (List detail, Members sheet).

---

## 1. Purpose and entry

Four forms that write list and item data. Each is one task: fill in a few fields, press one button.

| Form | Entry | Exits |
|---|---|---|
| Create list | Plus button on the Dashboard header; "Create a list" on the empty Dashboard | Created: the form closes and the new list opens. Cancelled: back to where it was started |
| Edit list | "Edit list" in the List detail actions sheet, shown when `canEditList` is true | Saved or cancelled: back to List detail |
| Add item | Plus button on List detail, shown when `canCreateItem` is true; "Add the first item" on an empty list | Added: back to the list, or on to Record purchase (section 6) |
| Edit item | "Edit" on Item detail when the item's `canEdit` is true | Saved or cancelled: back to Item detail |

Who sees what comes from capability flags, never from a role: `canEditList`, `canSetCoOwner`, `canCreateItem`, `canAddOffList`, and the item's `canEdit`. A form a caller cannot use is not offered; the app does not show it disabled.

## 2. Where this spec and the prototype differ

The prototype was drawn before several decisions and before the build. These are the differences and which one governs.

| # | Topic | Prototype | Shipped app | This spec |
|---|---|---|---|---|
| D1 | Presentation | Full-screen push with Back | Sheet with Cancel and a confirm button in the toolbar | **Full-height sheet** with the green header and a close (X) circle; the toolbar confirm button goes away. Nothing about navigation changes |
| D2 | Confirm button | One bottom button that names what is missing | Toolbar "Create", "Save", "Add" | **The prototype's bottom button** (design language 5.6). The button stays tappable; a tap on a dimmed button reveals every error at once |
| D3 | When errors show | After leaving a field | While typing for some fields | **After the field loses focus, or after a tap on the dimmed button.** Never while the person is still typing in it |
| D4 | Priority | Low, Medium, High | 1 to 10 stepper with a bands note | **Decided 2026-12-06:** three words, with the number shown beside the word, "Low (8)" (section 5.4) |
| D5 | "I already bought this" | Records the purchase inline, in the same form | Creates the item, then opens the Record purchase sheet for the new item | **The shipped two-step flow** (aligned 2026-12-06). The Record purchase sheet is the one place that holds cost, store, notes and the budget check. The form keeps the toggle and a summary line (section 6) |
| D6 | Image | Looks as soon as a link is entered; "Use a different image link" disclosure | Looks when focus leaves the URL field and on Return; visible image field and thumbnail; "Add image" button on Edit | **Shipped timing, prototype layout.** Never per keystroke. One status row; the manual image field sits behind the disclosure (section 7.3) |
| D7 | Removing a co-owner | Marked in the form, applied on Save, with Undo | Immediate, after a confirmation dialog | **The shipped behaviour.** A list update and a co-owner removal are two server calls; deferring one to Save would leave half a save when the second fails |
| D8 | Create: co-owner | "Add a co-owner" on the form | Not offered on Create | **Not offered** (decided 2026-12-06). Create stays one task; a co-owner is set from Edit list. The prototype's Create co-owner card is dropped |
| D9 | Create: name | Prefilled "Tommy's 2026 Christmas List" until edited | Empty with a placeholder | **Prefill** (section 3.2) |
| D10 | Create: an existing list for that person and year | Banner with "Open the existing list" | Banner with the message only | **The prototype**, using `details.existingListId` (section 3.4) |

## 3. Create list

### 3.1 Layout, top to bottom

1. **Header** (green, as List detail). Close circle at the left. Title "New list". Sentence "Who's it for?" with the supporting line "One list per person each year." Icon `list`. The header carries the chosen person's hue on its avatar once one is picked (design language 3.2).
2. **Error banner** (only after a failed create).
3. **WHO IT'S FOR** card: radio rows, one per choice. "You" first (brand green tile, "Your own list"), then each child (person hue tile, "Your child"). With no children the card shows only "You" and the helper line "Children you add in your profile can be chosen here." (shipped copy). There is no "Add a child" row; children are added in the profile.
4. **YEAR** card: "Christmas 2026" with a minus and a plus stepper (44pt circles), helper "One list per person each year". Range from `ListFormValidation.yearRange`.
5. **DETAILS** card: NAME, THEME (optional).
6. **WHO CAN SEE IT** card: radio rows Private ("Only people you add") and Public ("Anyone with the app can look at it"). The code lists four visibilities (`ListFormValidation.selectableVisibilities`: private, invite only, friends only, public); Invite only and Friends only both behave as Private on the server (P16), so they are not offered as choices. An existing list stored as one of them shows that row, selected and named, on Edit; choosing Private or Public replaces it. **Needs your confirmation (section 12, Q9).**
7. **Action bar:** the primary button (section 7.2).

### 3.2 Name prefill

The name starts as "NAME's YEAR Christmas List", for example "Tommy's 2026 Christmas List", and "My 2026 Christmas List" for yourself. It follows the recipient and the year until the person edits the name; after that it is never overwritten. The text uses the recipient's first name as the app stores it.

### 3.3 Fields

| Field | Required | Limit | Error (after blur or a tap on the dimmed button) |
|---|---|---|---|
| Name | yes | 1 to 200 characters after trimming | Empty: "Add a name for the list." Too long: "Names can be up to 200 characters." |
| Theme | no | at most 500 characters | "Keep this under 500 characters." |
| Year | yes | 2000 to 2100 (`yearRange`), set only with the stepper | No invalid value exists |

Text limits stop typing at the limit plus a few characters so a paste shows the error instead of silently cutting (the prototype uses 260 for the name field). Trimming happens on submit, never while typing.

### 3.4 States

| State | Behaviour |
|---|---|
| Default | Button reads "Add a name" while the name is empty; otherwise "Create list" |
| Saving | Button shows a spinner and "Creating list…"; the form is locked and dimmed |
| Save failed | Banner at the top: "Couldn't create the list" / "Your changes are still here. Check your connection and try again." with **Retry**. The form stays editable |
| Existing list (409 `LIST_ALREADY_EXISTS`; needs the repository change in section 12 item 10) | Banner: "NAME already has a 2026 list" / "There can be only one list per person each year." with **Open the existing list** when `details.existingListId` is present. Without it, the message only (the server hides lists the caller cannot see; infer nothing) |
| Recipient not found (404 `RECIPIENT_NOT_FOUND`) | Banner "Couldn't create the list" with the shipped copy; the picker refreshes |
| Children failed to load | The shipped full-error state inside the WHO IT'S FOR card, with Retry; "You" stays selectable |

## 4. Edit list

### 4.1 Layout

1. **Header:** close circle, title "Edit list", subtitle "NAME's YEAR list", sentence "Changes show for everyone" / "You can't change who it's for or the year." Icon `pencil`.
2. **Error banner** (only after a failed save or removal).
3. **FIXED AFTER CREATION** card: two read-only rows, the recipient (person hue tile) and the year, each with a lock icon. Not tappable.
4. **DETAILS** card: NAME, THEME (optional), with the same limits and errors as Create.
5. **WHO CAN SEE IT** card: the same radio rows as Create.
6. **CO-OWNER** card, shown only when `canSetCoOwner` is true or a co-owner exists:
   - A co-owner exists and `canSetCoOwner`: a row with the co-owner's tile, name (display name only, as shipped), "Co-owner", and two text buttons, **Change** and **Remove**. Change opens an email field and a Cancel row. Remove opens the confirmation (below). The email is checked with the project's email rule after trimming (`CoOwnerFormValidation`).
   - No co-owner and `canSetCoOwner`: the "Add a co-owner" row, then the email field as on Create.
   - A co-owner exists and not `canSetCoOwner` (a co-owner editing): the co-owner row without buttons. A co-owner never sees the "Add" row.
7. **Action bar:** the primary button.

### 4.2 Saving

The button reads "No changes yet" until something differs from the loaded values, then "Save changes". Only changed fields are sent (the shipped behaviour). A typed co-owner email is part of the same update. The recipient and the year are never sent.

Remove opens a confirmation (design language 5.8, destructive) with the shipped wording from `CoOwnerRemoveConfirmation`, kept as is: title "Remove NAME as co-owner?", message "NAME will no longer be a co-owner of this list.", buttons "Remove" (destructive) and "Cancel". It runs at once when confirmed; it does not wait for Save.

### 4.3 States

| State | Behaviour |
|---|---|
| Saving | Spinner and "Saving…" |
| Save failed | The same banner as Create with Retry. A failed removal retries the removal, not the save (shipped `EditRetry`) |
| List gone or read-only (404, or 422 `CANNOT_EDIT_ARCHIVED_LIST`) | The sheet closes; List detail leaves or shows its read-only state (shipped `ListScreenExit`) |
| Co-owner not found (404 `MEMBER_EMAIL_NOT_FOUND`) | The error sits on the co-owner email field using the shipped `ListError` message, with the same icon-plus-text treatment; nothing is saved |

## 5. Add item and Edit item

### 5.1 Layout

1. **Header:** close circle; title "Add an item" or "Edit item"; subtitle the list's title. Sentence:
   - Add, caller adds to their own list or can see everything (not a surprise): "What would you like to add?" / "Name and description are all it needs."
   - Add, a surprise (`canAddOffList` and the shipped `showsOffListNotice`): a chip "Surprise · NAME won't see this" and the sentence "Add a surprise gift" / "Other family members can see it." The chip text is the shipped `ItemFormCopy.offListSentence` plus the name; it is shown only to a caller who is allowed to know the item is hidden.
   - Edit: "Update the details" / "Only the fields you change are saved."
2. **Error banner** (only after a failed save).
3. **ITEM** card: NAME, DESCRIPTION (multiline, 3 to 6 lines, character count when under 300 left), LINK (optional), the image status row (7.3), and the disclosure "Use a different image link".
4. **DETAILS** card: PRICE, EACH (optional), the quantity stepper, PRIORITY (section 5.4).
5. **PURCHASE** card (Add only, section 6).
6. **Action bar:** the primary button.

### 5.2 Fields

| Field | Required | Limit | Error (after blur or a tap on the dimmed button) |
|---|---|---|---|
| Name | yes | 1 to 200 | Empty: "Add a name for the item." Too long: "Names can be up to 200 characters." |
| Description | yes (the server requires it) | 1 to 2000 | Empty: "Add a short description so people know what to look for." Too long: "Descriptions can be up to 2000 characters." |
| Link | no | absolute `http` or `https` URL with a host, no whitespace, no userinfo, at most 2048 | "Enter a web address that starts with http:// or https://." (shipped copy) |
| Image link | no | absolute `https` URL, same rules | "The image address must start with https://." (shipped copy) |
| Price, each | no (yes when "I already bought this" is on) | 0 to 999,999.99, up to two decimals | Not a number or too many decimals: "Enter an amount like 24.99, with up to two decimals." Too large: "Enter an amount under $1,000,000." Empty with the purchase on: "Enter what you paid so the purchase can be recorded." |
| Quantity | yes | 1 to 999, set only with the stepper | No invalid value exists (decided 2026-12-05) |
| Priority | yes | High, Medium or Low (section 5.4) | none |

The "$" sits in front of the price as its own element, outside the field, so the keyboard shows a decimal pad and the field never contains the symbol. The decimal pad has no Return key: the keyboard toolbar "Done" from spec 02 section 17 item 11 applies to every field in these forms.

### 5.4 Priority

A three-way segmented control, High, Medium, Low (decided 2026-12-06), and under it one line that shows the word with its number: "Low (8)". The code stores a number from 1 to 10; the bands are 1 to 3 High, 4 to 6 Medium, 7 to 10 Low (`ItemPriorityCopy`). Choosing a word sets the representative number: High 2, Medium 5, Low 8. The shipped stepper and its help text are removed; a short note under the line reads "High is 1 to 3, Medium 4 to 6, Low 7 to 10."

On Edit, the control starts on the band of the stored number and the line shows the stored number, so an item stored as 4 reads "Medium (4)". Tapping the band that is already selected changes nothing, and the number is sent only when the band changes (`makeUpdateInput` already sends priority only when it differs). VoiceOver speaks "Medium priority, 4". Item detail and the list rows show the same "Medium (4)" form wherever a priority word appears (spec 03 to follow).

### 5.3 Edit rules

- Only changed fields are sent. A stored link or image link that no longer passes the rules (a legacy `http` image) is not validated while it is unchanged, and the form shows no error for it (decision 17, shipped).
- Clearing a link or image link that had a value sends an empty string (never nil), as shipped.
- The button reads "No changes yet" until something differs.
- A save error stays in an inline banner with Retry and Dismiss (shipped); "not found" means the item is gone and the sheet closes (`ItemErrorPresentation.leavesScreen`).

## 6. "I already bought this" (Add item only)

Shown only when the caller can add and purchase (the shipped `OffListPurchaseOption.isToggleShown`). The PURCHASE card holds a switch row: "I already bought this" / "Others will see it's taken, so nobody buys it twice." Default on for a surprise item, as shipped.

- **On:** the price label becomes "PRICE PAID, EACH" and is required. A summary line sits under the card: "Records 2 × $24.99, $49.98 in total." (or "Enter the price to record the purchase." while the price is empty). The button reads "Add and record purchase".
- **Off:** the button reads "Add surprise gift" for a surprise, or "Add item".
- **After the item is created** with the switch on, the Record purchase sheet opens for the new item with the price and quantity prefilled (shipped). The sheet owns cost, store, notes and the budget check; this form does not repeat any of it.
- **If the sheet is cancelled:** the item stays on the list, unpurchased. A toast on the list reads "Item added. Record the purchase from the item any time."
- **If the create itself fails:** the form stays open with the banner; no purchase is attempted.

## 7. Shared form anatomy

### 7.1 Rows and cards

Cards hold related fields: surface fill, 1pt line border, radius 20 (design language 4). Each field is a 52pt minimum row with the label in caps above the value (12pt, 800, tracking 0.04em), the value 17pt 600, a 1pt separator between rows. Focus tints the row `primary` at 6%. An error tints the row `accent` at 10% and puts an icon (`exclamationmark.circle`, accent colour) plus one line of `text` colour under the value. Colour never carries the error alone.

Group labels sit above each card: a small tile (about 24pt, 8pt radius) and the caps label. The tile is capped at 44pt at accessibility sizes (spec 02 section 17 item 16, F10). Radio rows are 60pt minimum with a 24pt ring; the selected row has the primary fill ring and a primary 12% tint. The unselected ring is `text` at 58% so it passes 3:1.

### 7.2 Action bar

The primary button docks above the keyboard or the tab bar's former position with a fade (design language 5.6) and is 54pt tall (48 compact). It never sits in the toolbar. At accessibility sizes it is not pinned: it moves to the end of the scroll content (spec 02 section 17 item 1) and grows with its label with at least 14pt of vertical padding (item 15). The disabled label names what is missing and is the only place that says so; the dimmed fill keeps the label at 4.5:1 (spec 02 item 10).

Button labels, in the order they are checked (the first that applies):

| Form | Labels |
|---|---|
| Create list | "Add a name", "Shorten the name", "Shorten the theme", then "Create list"; busy "Creating list…" |
| Edit list | the same three plus "Check the email" when a co-owner email is open and invalid, then "No changes yet", then "Save changes"; busy "Saving…" |
| Add item | "Add a name", "Add a description", "Fix the link", "Fix the price" ("Enter the price you paid" when the purchase is on and the price is empty), "Shorten the text", then "Add item", "Add surprise gift" or "Add and record purchase"; busy "Adding item…" |
| Edit item | the same checks, then "No changes yet", then "Save changes"; busy "Saving…" |

### 7.3 Image row (items)

One status row under the link field, a live region:
- **Looking:** spinner, "Looking for a picture…", "You can keep going while we look."
- **Found:** a 64pt thumbnail, "Found a picture", "From HOST." (the link's host only, never the full link) or "Using your image link."
- **None:** a placeholder tile, "No picture", and either "We couldn't find one on that page. The item still saves." or "Add a link and we'll look for one."

No picture is never an error. The lookup runs when focus leaves the link field and on Return, never per keystroke (shipped, IMG1-P3); a typed image link is never overwritten. The disclosure "Use a different image link" reveals the image link field and its error line; "Hide image link" closes it. On Edit, when the item has a link and no picture, the row also offers "Find a picture" (the shipped Add image action, same lookup). No link is written to logs.

### 7.4 Closing a dirty form

Decided 2026-12-06, one rule for every form (this also settles the open question on Manage purchase). The close circle on a form with unsaved changes asks: "Discard changes?" with "Discard" (destructive) and "Keep editing". On a form with no changes it closes at once. Swipe-to-dismiss is disabled while the form is dirty or saving. This is a destructive confirmation, which design language 5.8 allows.

## 8. Accessibility

- Every label is tied to its field (the field's accessibility label is the label text without the caps styling). The error line is part of the field's accessibility value, and focus loss that reveals an error announces it once.
- A tap on the dimmed button announces the first error and moves focus to that field (spec 02 section 16 item 2 backlog item, now applied here).
- Radio groups are one element each with the selected row marked; Dynamic Type to the largest accessibility size without truncation or mid-word breaks (rows stack the tile above the text at accessibility sizes).
- Priority speaks "Medium priority, 4"; the quantity stepper speaks its number.
- The surprise chip and the sentence are one element; nothing on a form uses colour alone; targets are at least 44pt; Reduce Motion removes the spinner animation and the sheet transition.
- The recipient never sees wording about hidden items: a form on the caller's own list carries none (the shipped capability rule).

## 9. Test scenarios

Lanes as in spec 01 section 8. IDs match the prototype's switcher where one exists.

| ID | Prototype | Given | Then | Lane |
|---|---|---|---|---|
| FRM-1 | ln1 | Create list with two children | Picker lists You and both children; name prefilled "Tommy's 2026 Christmas List"; changing the recipient changes the name until it is edited | Mock |
| FRM-2 | ln2 | Create list with no children | Only "You"; helper line; name "My 2026 Christmas List" | Mock |
| FRM-3 | ln3 | Create where Tommy already has a 2026 list | Banner with "Open the existing list" when `existingListId` is present, message only when not | Fixture |
| FRM-4 | ln4 | Create fails | Banner with Retry; fields kept; Retry sends the same request | Fixture |
| FRM-5 | | Empty name | Button reads "Add a name"; a tap shows the name error and focuses the field | Mock |
| FRM-6 | | Edit list: co-owner email invalid, then not found (404) | The invalid-email message, then the shipped not-found message on the field; nothing saved | Mock, Fixture |
| FRM-26 | | Edit item priority | Item stored as 4 opens on Medium and reads "Medium (4)"; tapping Medium sends nothing; choosing Low sends 8 and only `priority` | Mock |
| FRM-7 | le1 | Edit list as owner with a co-owner | Fixed rows locked; Change and Remove shown; button "No changes yet" until a change | Mock |
| FRM-8 | le2 | Edit list as owner, no co-owner | "Add a co-owner" row | Mock |
| FRM-9 | le3 | Edit list as co-owner (`canSetCoOwner` false) | Co-owner row has no buttons; no "Add" row | Mock |
| FRM-10 | | Remove co-owner | Confirmation with the shipped wording; confirmed removal runs at once; failure retries the removal | Mock, Fixture |
| FRM-11 | | Edit list on an archived list (422) | The sheet closes and List detail reflects it | Fixture |
| FRM-12 | in1 | Add item as owner (not the recipient) | No purchase card; header sentence 1; button "Add a name" until name and description | Mock |
| FRM-13 | in2 | Add item on your own list (recipient) | No wording about hidden items anywhere; no purchase card | Mock |
| FRM-14 | in3 | Add item as a family member | Surprise chip; purchase switch on by default; summary line; button "Add and record purchase" | Mock |
| FRM-15 | in4 | Surprise with a price that will go over budget | Add succeeds; Record purchase opens prefilled; the budget check lives in that sheet (spec 02 LST scenarios) | Mock |
| FRM-16 | in5 | Item created, Record purchase sheet cancelled | Item on the list unpurchased; toast "Item added. Record the purchase from the item any time." | Mock |
| FRM-17 | in6 | Add item fails | Banner with Retry; fields kept; nothing sent twice | Fixture |
| FRM-18 | | Price "abc", "12.345", "1000000" | The three price messages in section 5.2, after blur or on a tap | Mock |
| FRM-19 | | Link "ftp://x" and image link "http://x" | The two shipped messages | Mock |
| FRM-20 | | Link entered, focus leaves | Lookup runs once; image row Looking, then Found or None; typing in the image field is never overwritten | Mock (provider mock) |
| FRM-21 | ie1 | Edit item, change only the name | Only `name` is sent; unchanged legacy `http` image link shows no error | Mock |
| FRM-22 | ie2 | Edit your own surprise as a member | Same form; no extra wording | Mock |
| FRM-23 | | Dirty form, tap close | "Discard changes?"; Keep editing returns; Discard closes | Mock |
| FRM-24 | | Largest Dynamic Type, light and dark, every form | No truncation or mid-word break; button at the end of the scroll with padding; Done above the keyboard; accessibility audit passes | Fixture |
| FRM-25 | | Capability flags | No Edit list without `canEditList`; no Add item without `canCreateItem`; no co-owner card without `canSetCoOwner` or a co-owner | Mock |

## 10. Identifiers (for tests)

Existing identifiers are kept where the control survives: `createList.nameField`, `createList.themeField`, `createList.yearStepper` (now the two circle buttons `createList.year.previous` and `createList.year.next`, with the value in the label), `editList.nameField`, `editList.themeField`, `editList.coOwnerEmailField`, `editList.removeCoOwnerButton`. Changes: `createList.recipientPicker` and `createList.visibilityPicker` and `editList.visibilityPicker` become radio groups of the same names, one row each as `createList.recipient.<id>` and `<form>.visibility.private` and `<form>.visibility.public`; `createList.createButton` and `editList.saveButton` become the action bar button (same names); `createList.cancelButton` and `editList.cancelButton` become the close circle (same names). New: `editList.coOwner.change`, `editList.coOwner.add`, `form.discard.confirm`, `form.discard.keepEditing`, `item.add.*` and `item.edit.*` prefixes follow the existing item identifiers, plus `item.priority.segmented`, `item.priority.value`, `item.imageStatus`, `item.imageLinkToggle`, `item.purchaseToggle`, `item.purchaseSummary`, `buy.keyboardDone` (shared).

## 11. Icons (SF Symbols, to verify in the SF Symbols app)

close `xmark`; list `list.bullet`; person `person`; people `person.2`; year `clock`; lock `lock`; globe `globe`; mail `envelope`; pencil `pencil`; plus `plus`; minus `minus`; gift `gift`; surprise `sparkles`; tag `tag`; purchase `bag`; image `photo`; link `link`; alert `exclamationmark.circle`; check `checkmark`; priority bars: the three-capsule glyph from spec 02 (drawn).

## 12. Decisions and open items

Decided by Brian, 2026-12-06:

1. **Priority:** three words with the number shown, "Low (8)" (section 5.4). Interpreted as a three-way control; if you meant to keep a 1 to 10 stepper whose label reads "Low (8)", say so and section 5.4 changes.
2. **Description is required** on every item.
3. **No co-owner on Create** (D8). Create has no co-owner card and no co-owner error.
4. **"I already bought this":** the shipped two-step flow (D5, section 6).
5. **Image lookup** on field blur and Return only (D6, section 7.3).
6. **Bottom action bar** replaces the toolbar confirm button (D2, section 7.2).
7. **Discard prompt** on every dirty form (section 7.4); one rule, including Manage purchase.
8. **Person hue persists** across launches, per design language 3.2 (spec 02 item 14, Q3, updated). Carried by POLISH6.

9. **Visibility rows (confirmed 2026-12-06).** The app offers four visibilities today (private, invite only, friends only, public). The server treats invite only and friends only as Private (P16). Create and Edit offer Private and Public only; an existing list stored as another value shows that row on Edit until changed.

Still open:

10. **Existing-list link (data ask, answered 2026-12-06).** The generated client already exposes the id: `ListAlreadyExistsError` carries `error.details.existingListId` as an optional string, set by the server only when the caller can view the existing list (owner, co-owner, active member, or a PUBLIC list; an archived list counts). The app discards it today: `GeneratedClientListRepository.swift` (about line 115) matches `.conflict` and throws `ListError.duplicateRecipientYear` without reading the body. The Forms package changes that case to read `response.body.json.error.details?.existingListId` (with `try?`, as the `.notFound` case does) and carries it on the error, for example `duplicateRecipientYear(existingListId: String?)`. The form shows "Open the existing list" when it is non-nil and the message only when it is nil; a nil means nothing, because the server also hides lists the caller cannot see. Tests: add the id to the wire fixture in `ListWireSupport.swift` and cover both shapes (FRM-3). No contract change: the 409 schema is unchanged since the app's revision 51 spec; re-sync `contract/openapi.json` when the iOS side next picks up the API.
11. **"Add a child" from Create:** not built (children are added in the profile). Revisit with the Profile spec.
12. **Edit item entry points** are still open in spec 03.
13. **Copy not yet checked against code:** the Add item error strings and the `ListError` messages for the co-owner and recipient errors were written from the prototype; the package should reuse the shipped strings where they exist and flag any that differ.
14. **FRM1 review (2026-12-07, branch `feat/frm1-forms`; rulings supersede the body text above where they conflict).**
    - Destructive confirmations and the discard prompt are alerts (Cancel plus the action), not popover dialogs; design language 5.8 follows.
    - 422 on an archived list: keep the sheet open with the shipped banner, Dismiss only (no Retry, it cannot succeed). FRM-11 becomes that behaviour and needs a mock path.
    - Price errors: one message, "Enter a price from 0 to 999,999.99 with at most two decimals." (replaces the two in 5.2; FRM-18 asserts this one). The quick record sheet adopts it in the purchase-forms restyle.
    - Purchase row: drop the footer "You'll review the purchase next. It needs a price."; the subtitle, summary line and button label carry it. The VoiceOver hint stays.
    - Edit item has no list-title subtitle. The surprise chip is "Surprise · NAME won't see this" (5.1 corrected; `offListSentence` is removed).
    - An emptied stored price: on blur the field reverts to the stored value with the note "A saved price can't be cleared. You can change it." Clearing a price through the API is a backlog ask.
    - After Create the new list opens (section 1 stands); `createList` returns the created list.
    - Image host shown without `www.` and without a port. Close is disabled while saving (7.4). Pushed screens (Manage purchase) use the system back button; the close circle is for sheets.
    - Selected radio rows use the text colour for secondary text (muted is 4.39:1 on the tint). Field value 17pt per 7.1.
    - Edit list save-failed banner gets the title "Couldn't save the changes" and the "Your changes are still here..." line for server and network errors. One 409 wording everywhere: "There can be only one list per person each year." (`ListError.userMessage` aligned). Retry replaces "Try Again" app-wide.
    - Keyboard up: the action bar hides and Done sits in the keyboard accessory; the focused field scrolls clear. At accessibility sizes text fields are multi-line. Labels are caps on every field; placeholders show an example, never repeat the label.
    - Extra identifiers are accepted; "Open the existing list" gets `createList.openExisting`.
    - Primary button shape (Brian, 2026-12-07: be consistent): radius 18 per design language 5.6, applied app-wide in one sweep package (replaces the shipped capsule; `ButtonChromeScanTests` updated with it). Forms keep the capsule until that package lands.
15. **FRM1 pack review (2026-12-07, 214 frames, design chat).** Added to the FRM2 list:
    - Edit list, accessibility sizes: the co-owner card buttons break mid-word ("Chang/e", "Remo/ve"). Stack Change and Remove as full-width rows, 44pt minimum, no mid-word breaks.
    - Accessibility sizes: the priority segmented control and the quantity stepper stay tiny while the text around them is huge. At accessibility sizes priority becomes three stacked radio rows (as Visibility); quantity uses two large circle buttons. At normal sizes quantity also uses the two circle buttons of the Year row, for one stepper style.
    - Accessibility sizes: banners put the message in a narrow column beside the icon (about two words a line). The icon sits on the title line; the message and buttons use the full width.
    - Accessibility sizes: the header takes the whole first screen (Add item about 600pt). Keep close, title and subtitle in the header; the sentence and the surprise chip become the first row of the form.
    - Accessibility sizes with the keyboard up (in3): the focused price field is hidden behind the keyboard and Done. Covered by the keyboard rule above; test it.
    - Price field with the purchase switch on: label "PRICE PAID, EACH" but the placeholder says "Price (optional)". The placeholder shows an example ("24.99").
    - Seen and fine: radio rows and fixed rows in both themes, 409 and failure banners at normal size, disabled "No changes yet" button, Medium (5) and Medium (4) lines, surprise chip, Open the existing list, Dismiss-only banners, no hidden-item wording on in2.
    - Not opened by the design chat (patterns match opened frames): le3 normal; ln2, in1, in2, in4, in5 and ie2 at accessibility5; ie2 normal.

## 13. Contrast (computed in the prototype's notes panel, both themes)

Every row passes: muted text on card 4.5:1, button label on green, header text on both gradient ends, error text and icon on the tinted field, focused field text, selected option label on its tint, unselected radio ring against the card (3:1), switch track against the card (3:1), link text on card, priority bars against the card in all eight person hues (3:1). A change to any token must keep each row passing.
