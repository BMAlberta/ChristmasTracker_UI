# iOS spec 03: Item detail and Manage purchase

Status: draft v1, 2026-12-04, from the design chat. Prototype: the Item detail prototype in the design chat (scenario IDs below match its scenario switcher where they exist; the artifact link is added when it is republished). Shared values (type, colour, radii, components) are in `Docs/design/ios-design-language.md` and are not repeated here. The List detail spec is `Docs/design/ios-spec-02-list-detail.md`; this screen is where its item rows lead, and the Record purchase sheet is the same component as its section 8. Test approach is `Docs/process/ios-ui-testing-proposal.md`.

The iOS orchestrator chat turns this into packages. Nothing here changes the API or the capability model. Where the spec needs data the API may not give, it is listed in section 15.

Built against the code as of 2026-12-04 (`ItemDetailView`, `ItemDetailState`, `ItemPermissions`, `ManagePurchaseView`) and `client-guide.md` sections 7.5 to 7.8. Section 14 lists which existing parts change.

---

## 1. Purpose and entry

One item on one list. For someone who can shop it answers "what is this, has it been bought, what did I pay, and what do I still need to do for my purchases?" (shipping, wrapping, notes). For the person it is on, it answers "what did I ask for?" and lets them edit or delete it. It is where a purchase is recorded from a single item and where the buyer manages their own purchases.

Entry: an item row, card or Buy-adjacent tap on List detail; the contextual link from Purchases history (item). Exits: back to the list; the pencil or "Edit item" to Edit item (Forms spec); the Record purchase bar to the Record purchase sheet (List detail spec section 8, same component); a purchase row to Manage purchase (section 9, pushed); the Link row to the system browser; Delete item to a confirmation sheet.

## 2. What decides what you see

Visibility and actions come from capability flags, never from a role.

| Flag | Source | Decides |
|---|---|---|
| `canSeeGiftActivity` | list capabilities | The status sentence, stat cells, "Last updated", and the whole Your purchases section. Without it the item always reads as a plain entry with no counts and no hint that anything is hidden |
| `canSeeOffList` | list capabilities | Whether a Surprise item is shown at all, and its Surprise chip and "Added by" row |
| `canPurchase` | list capabilities | The Record purchase bar |
| item `canEdit` | item (P25) | The header pencil and the Edit item row |
| item `canDelete` | item (P25) | The Delete item row |
| `isRecipient` | list capabilities | The wording of the sentence only ("On your list") |
| archived | list status | Client rule, section 11 |

Views that result (same four as List detail):

| View | Who | What they see |
|---|---|---|
| Shopper | Owner or co-owner who is not the recipient | Everything: sentence, cells, details, Your purchases, Manage item, Record purchase bar |
| Member | Family member | Same; Manage item only if `canEdit` is true for that item (their own surprises) |
| Recipient (blind) | The person the item is on | Sentence "On your list", details, Manage item. No status, cells, purchases, bar, "Last updated" |
| Viewer | Read-only follower, or a blind co-owner | Sentence "On NAME's list", details. Manage item only if `canEdit` |

**Privacy (built in, not optional):**
- The blind views (recipient and viewer) never receive or render purchase state, counts, spend, who bought, "Last updated" (it changes when someone buys), or the Delete explanation. No copy, icon, empty slot or accessibility label hints that something is hidden.
- Your purchases lists only the caller's own purchases, from the caller's own array in the item response. Another person's purchase never appears, not even as a count of who. The current screen shows each purchase's purchaser name; that is removed.
- "Already bought" says nothing about who.

## 3. Layout, top to bottom

1. **Header** (brand green gradient, rounded bottom, motif): nav row, title block, optional surprise chip, state sentence, optional stat cells.
2. **Stale banner** (only when a refresh failed): "Couldn't update. Showing saved data." with Retry.
3. **Details card**: image, description, rows.
4. **YOUR PURCHASES · n** (only when `canSeeGiftActivity` and the caller has purchases).
5. **MANAGE ITEM** (only when it has at least one row).
6. **Record purchase bar** docked above the tab bar (section 8).
7. Tab bar stays visible (Lists tab selected).

## 4. Header

### 4.1 Nav row
Back (44pt circle, "Back to LIST TITLE"); edit pencil (44pt circle, "Edit item", shown when `canEdit` and the list is not archived).

### 4.2 Title block
The item name as the screen title (wraps to as many lines as it needs; never truncated) and the list title beneath it as the one meta line. The header uses the person's hue only for the motif tint; there is no avatar tile here.

### 4.3 Surprise chip
For a Surprise item the viewer may see: a chip "Surprise · hidden from NAME" with the sparkle icon, above the sentence. It is a neutral chip (design language 5.5), always with the icon and words.

### 4.4 State sentence
About this item only. First matching rule wins. Icons follow design language 5.1: calm tone gets the check circle; every no-tone sentence gets the `gift` icon.

| # | Condition | Tone | Headline | Supporting line |
|---|---|---|---|---|
| 1 | You are the recipient | none | On your list | Edit it any time. |
| 2 | No gift activity, not the recipient, `canEdit` | none | On NAME's list | Manage this item. |
| 3 | No gift activity, not the recipient, not `canEdit` | none | On NAME's list | You're following this list. |
| 4 | Status Available | none | Available | Nobody has bought this yet. |
| 5 | Status Partial | none | n of m bought | k still needs buying (singular "needs", plural "need") |
| 6 | Status Purchased and you have purchases | calm | You bought this | One purchase: "You paid $X." More: "n purchases, $X in total." |
| 7 | Status Purchased and you have none | none | Already bought | Someone else has this covered. |
| 8 | Status Wrapped (reserved, never set in version 1) | none | Wrapped | This one is ready to give. |
| 9 | Status Gifted (reserved, never set in version 1) | calm | Gifted | This one has been given. |

Rule 5 uses the server's counts (`quantityPurchased`, `quantityRemaining`), never computed here. "Already bought" (rule 7) and the partial rule do not say who. A Partial item bought partly by you still reads as rule 5; your purchases are in the list below.

### 4.5 Stat cells
Shown only when `canSeeGiftActivity`. Three cells, the same stronger tint as List detail (26% light, 22% dark; numbers mixed 30% toward `text`):

| Cell | Value | Sub line | Colour |
|---|---|---|---|
| WANTED | quantity requested | "item" or "items" | neutral (secondary background, number in `text`) |
| BOUGHT | `quantityPurchased` | "of N" | bought |
| YOU PAID | the sum of your purchases, "$0.00" with none | "n bought" or "nothing yet" | spent |

The prototype coloured WANTED with the shipping colour. That breaks the usage rule (metric colours only on numbers that carry their own meaning), so WANTED is neutral. Cells wrap to two rows at larger Dynamic Type.

## 5. Details card

Attached to the header (square top corners, 20pt bottom), a card with:

- **Image** (hero). The item's image under the existing image rules (the thumbnail validates the value). With no image: a placeholder tile with the `photo` symbol and the caption "No photo".
- **Description**, or the muted line "No description." Long text wraps; a long unbroken token (a URL) breaks at the card edge.
- **Rows** (label left, value right, 1pt separators, wrapping at large type):
  - Price: "$X" with " each" when the quantity wanted is above 1; "Not set" when none.
  - Quantity wanted: the number.
  - Priority: three-bar glyph plus the word (High, Medium, Low). Map: 1 to 3 High, 4 to 6 Medium, 7 to 10 Low (1 is highest; spec 02 section 5.4). The label does not repeat the word ("Priority", not "Priority 2").
  - Link: the host name (for example `lego.com`) with the external-link symbol, a 44pt button that opens the system browser. Shown only for an absolute http or https URL; otherwise the row is not drawn.
  - Added by: only for a Surprise item the viewer can see: "You" when the viewer added it, otherwise "A family member" (section 15 asks for the real name).
  - Last updated: only with `canSeeGiftActivity`; a date.

## 6. Your purchases

Header "YOUR PURCHASES · n" (bag icon, bought colour), a card of rows, then the hint "Only you can see these."

Each row is one button to Manage purchase:
- Title "QTY × ITEM NAME".
- Meta line "$COST · STORE · DATE" (store omitted when empty; the date is short, "Nov 12", with the year when it is not the current year).
- Pills on a line below: the shipping pill and, when set, the Wrapped pill.
- Chevron.

Shipping pills (design language 5.5):

| Shipping status | Pill |
|---|---|
| NOT_TRACKED | neutral, "Not tracked" |
| NOT_SHIPPED | outline, "Not shipped yet" |
| SHIPPED | route tint, truck icon, "Shipped" |
| DELIVERED | green tint, check, "Delivered" |

Wrapped pill: cocoa tint, gift icon, "Wrapped". This is the purchase's own `wrapped` flag (revision 51, buyer only); it is separate from the item's reserved Wrapped status, which version 1 never sets. A buyer can scan which gifts still need wrapping.

## 7. Manage item

Header "MANAGE ITEM" (pencil icon), a card of rows, each at least 64pt:

| Row | Shown when | Notes |
|---|---|---|
| Edit item | `canEdit` and not archived | Opens Edit item (Forms spec). The same action as the header pencil; the row is the one at the bottom of the scroll |
| Delete item | `canDelete` and not archived | Plain text row in cranberry with the trash icon. Opens the confirmation sheet below |
| Delete item (explained) | `canSeeGiftActivity`, `canEdit`, not `canDelete`, not archived | Dimmed, not tappable, with the line "Can't delete an item that has purchases." |

The explained row exists only for viewers who can see gift activity. A blind viewer with `canDelete` false sees no Delete row at all and no explanation, because the explanation would reveal that purchases exist. The section is not drawn when it has no rows.

**Delete confirmation sheet** (destructive sheet, design language 5.8): title "Delete this item?", body "ITEM NAME will be removed from NAME's list.", primary "Delete item" (cranberry), secondary "Cancel". On success the screen closes back to the list and the list shows the toast "Item deleted". A failure shows the standard inline banner on this screen with a retry, never a toast.

## 8. Record purchase bar

A primary button "Record purchase" (cart icon) docked above the tab bar with a fade, so it stays in reach in a store (design language 5.6). Shown only when all of these hold: `canPurchase`, the list is not archived, and the item is Available or Partial. It is not shown for a Purchased, Wrapped or Gifted item, matching the list rows' Buy buttons. The current screen shows the button for every `canPurchase` viewer; that is changed.

It opens the Record purchase sheet from List detail section 8, the same component with the same server-driven budget check, rejected-cost message, toast and error rules. On success the sheet closes, this screen refreshes in place (sentence, cells, purchases, bar), scroll position is kept, and the toast "Purchase recorded" shows. When the last open unit is bought the bar disappears.

## 9. Manage purchase (pushed screen)

Reached from a purchase row. It manages one of the caller's own purchases. Header "Your purchase" with the item name beneath, a back circle (44pt, "Back to ITEM NAME"), and a sentence by shipping status:

| Shipping status | Icon | Headline |
|---|---|---|
| DELIVERED | check circle | Delivered |
| SHIPPED | truck | On its way |
| NOT_SHIPPED | bag | Waiting to ship |
| NOT_TRACKED | bag | Recorded |

Supporting line: "QTY × for $COST", plus " · Wrapped" when wrapped.

Sections, in order:

1. **DETAILS** (wallet icon, spent colour): read-only rows: Quantity, Total cost, Per item (only when quantity is above 1), Store (when set), Order number (when set), Purchased (date). Below: "Quantity and cost can't be changed. To correct them, delete this purchase and record it again."
2. **SHIPPING** (truck icon, route colour): a radio group of the four statuses (Not tracked, Not shipped yet, Shipped, Delivered) and a Tracking number field (characters capitalised, 100 maximum). Primary "Save shipping", disabled until the status or the tracking number changed. Saving sends the status and tracking number to the shipping endpoint; the toast "Shipping saved".
3. **WRAPPING** (gift icon, wrapped colour): a switch row "Wrapped" with the helper line "Mark it once the gift is wrapped." (when on: "Marked as wrapped."). It saves the moment it is flipped, and the toast says "Marked as wrapped" or "Marked as not wrapped". If the save fails the switch returns to its old position and the inline banner explains. Wrapping is independent of shipping status and of the item's status.
4. **NOTES** (pencil icon): a multi-line field "Notes for yourself" (1,000 maximum). Primary "Save notes", disabled until changed; the toast "Notes saved". Emptying the field clears the notes (the client sends an empty string).
5. **Delete purchase**: a cranberry text button "Delete purchase" opens the confirmation sheet. Below it: "Only you can see this purchase."

Shipping and Notes have their own Save buttons because the server updates them through different operations. Wrapped is its own operation too.

**Unsaved changes.** Leaving the screen while Shipping or Notes has unsaved edits shows a short sheet: "Discard your changes?" with "Discard changes" (destructive) and "Keep editing". Without edits the screen closes with no prompt. (Section 15 asks Brian to confirm; the prototype discards silently.)

**Delete purchase sheet** (destructive sheet): title "Delete this purchase?", an alert-neutral panel naming it ("QTY × ITEM NAME for $COST") and the effects: "The item's status and counts update, and $COST comes off what you've spent. Its shipping details are removed too. This can't be undone, but you can record the purchase again." The sheet does not predict the item's new status: the server recomputes it from the remaining purchases (S14) and the client does not repeat that logic (the same lesson as the budget check in List detail). Primary "Delete purchase" (cranberry), secondary "Cancel". On success the screen pops to Item detail, which refreshes, and the toast "Purchase deleted" shows.

A purchase that no longer exists (404, for example deleted on another device) pops back to Item detail and refreshes, with no error shown (existing behavior kept).

## 10. States

| State | Behaviour |
|---|---|
| Loading | Header skeleton (title, one line, sentence), a details skeleton. No stat-cell row: showing cells before the view is known would flash them for a blind recipient. VoiceOver: busy. Reduce Motion: static |
| Stale | Banner "Couldn't update. Showing saved data." with Retry; content stays; Retry refreshes and shows "Updated just now" |
| Error with no cache | The full-error state (design language 5.12): "Couldn't load this item", Retry |
| Item gone (404) | Empty-card pattern, not an error: a tinted tile with the alert icon, "This item isn't available", "It may have been removed from the list.", primary "Back to the list". No Retry. The screen does not close by itself |
| Archived | No pencil, no Edit item or Delete item rows, no Record purchase bar. Your purchases and Manage purchase still work (section 11) |
| Mutating | The action that is running shows a spinner in its button and the other actions on the screen are disabled; no full-screen blocker |

## 11. Archived lists

The flags ignore list status (client-guide L16), so the server would still let someone edit or delete an item on an archived list. The app hides the Edit and Delete rows, the header pencil and the Record purchase bar there, the same deliberate deviation as List detail (spec 02, plus and Buy). Manage purchase stays available on an archived list: shipping, wrapping and notes are the buyer's own data, deleting a purchase is allowed by the server, and a buyer may still be waiting on a delivery after the list is archived. Section 15 asks Brian to confirm this split.

## 12. Accessibility

- The header sentence (chip, headline, supporting line) is one VoiceOver element.
- Details rows are label and value pairs read together ("Price, $79.99 each"). The Priority row reads "Priority, High". The Link row is a link: "Open lego.com in your browser".
- A purchase row is one element: "Purchase of QTY for $COST at STORE, SHIPPING STATUS, wrapped. Manage". The hint says it opens the purchase.
- Section labels are headings. The radio group is a group named "Shipping status" with the selected option marked. The Wrapped row is a switch.
- A disabled Save button announces why through its state, not its colour; the hint after a change is the toast.
- The Delete item explained row reads "Delete item, unavailable. Can't delete an item that has purchases."
- Focus returns to the control that opened a sheet when it closes.
- Targets at least 44pt; rows at least 64pt. Dynamic Type to the largest accessibility size without truncation: cells reflow, the hero image keeps its ratio, the bar grows with its label but its button stops at 56pt.
- Status is words plus icon; no state is colour only.

## 13. Test scenarios

Lanes as in the Dashboard spec: **Mock**, **Fixture**, **E2E**. The first lane listed is the default. The foundation package decides the final lane for each.

| ID | Prototype scenario | Given | Then | Lane |
|---|---|---|---|---|
| ITM-1 | open | Shopper, Available item | Rule 4 sentence; three cells; details; no Your purchases; Record purchase bar | Mock or E2E |
| ITM-2 | part | Partial item, one purchase by you | Rule 5 "1 of 3 bought" and "2 still need buying"; one purchase row; bar stays | Fixture |
| ITM-3 | mine | Purchased by you, shipped | Calm rule 6 "You bought this"; Shipped pill; no bar | Mock or E2E |
| ITM-4 | multi | Three purchases: shipped, wrapped, untracked | "3 purchases, $X in total"; each pill set correct; Wrapped pill on the wrapped one | Fixture |
| ITM-5 | other | Purchased by someone else | Rule 7 "Already bought"; no Your purchases; YOU PAID $0.00 "nothing yet"; no bar | Fixture |
| ITM-6 | sur | Surprise you added | Chip "Surprise · hidden from NAME"; "Added by You" row | Fixture |
| ITM-7 | wrap, gift | Item status Wrapped; item status Gifted | Rules 8 and 9 render; reserved states | Fixture |
| ITM-8 | view | Member, `canEdit` false | No pencil, no Manage item section | Fixture |
| ITM-9 | recip | Blind recipient | Rule 1; no cells, purchases, bar, "Last updated"; Edit and Delete shown by flags | Mock or E2E |
| ITM-10 | viewer | Read-only follower | Rule 3; no actions; nothing about purchases | Fixture |
| ITM-11 | arch | Archived list | No pencil, Edit, Delete or bar; Your purchases and Manage purchase work | Fixture |
| ITM-12 | long | Very long name, description, URL token; no image, no link | Wraps everywhere; "No photo"; no Link row; no truncation | Fixture |
| ITM-13 | loading | Request held | Skeleton without cells; busy label; then content | Fixture |
| ITM-14 | gone | 404 on load | "This item isn't available" with Back to the list; no Retry | Fixture |
| ITM-15 | stale | Refresh fails with cached data | Banner with Retry; data kept; Retry clears it | Fixture |
| ITM-16 | error | Load fails, no cache | Full-error state "Couldn't load this item" with Retry | Fixture |
| ITM-17 | bar | Shopper, Partial item | Bar opens the List detail Record purchase sheet; success updates sentence, cells and list; the bar goes when fully bought | Mock; E2E (lane B) |
| ITM-18 | delete item | Item with no purchases, `canDelete` true | Sheet names the item; Delete returns to the list with "Item deleted"; Cancel changes nothing | Mock |
| ITM-19 | delete explained | Shopper, `canDelete` false with purchases | Dimmed row with "Can't delete an item that has purchases." | Fixture |
| ITM-20 | delete hidden | Blind recipient, `canDelete` false | No Delete row and no explanation anywhere in the accessibility tree | Fixture |
| ITM-21 | ship | Manage purchase | Save shipping disabled until a change; saving updates the pill and shows "Shipping saved"; clearing tracking sends an empty string | Mock |
| ITM-22 | wrap | Manage purchase | Switch saves at once with the matching toast; a failed save reverts the switch and shows the banner | Fixture |
| ITM-23 | notes | Manage purchase | Save notes disabled until a change; saving shows "Notes saved"; emptying clears | Mock |
| ITM-24 | delete purchase | Manage purchase | Sheet states effects without predicting a status; success pops with "Purchase deleted" and the item refreshes | Mock; E2E (lane B) |
| ITM-25 | discard | Unsaved edits | Back shows "Discard your changes?"; Keep editing stays; no edits closes without a prompt | Mock |
| ITM-26 | privacy | Blind views, other buyers | No purchase state, spend, who bought, "Last updated" or other buyers' purchases in the accessibility tree | Mock or E2E |
| ITM-27 | large text | Largest Dynamic Type, light and dark | Cells reflow; no truncation; bar stays reachable; accessibility audit passes | Fixture |
| ITM-28 | link | Item with a link | Row shows the host; tapping opens the system browser; a non-http link is not drawn | Mock |
| ITM-29 | purchase gone | Purchase deleted elsewhere | Manage purchase pops back to Item detail and refreshes without an error | Fixture |

Component snapshots (shared parts used here): header with sentence, stat cell (neutral, bought, spent), details row, priority glyph, shipping pill, Wrapped pill, purchase row, Manage item row (normal, dimmed), Record purchase bar, radio option, switch row.

## 14. What changes in the existing code

- `ItemDetailView`: rewritten onto the layout above. The "Purchase Status" card (progress bar, "n remaining", purchase rows) is removed; its content moves to the sentence, the cells and Your purchases.
- `ItemDetailState`: gains the rule table (4.4), the cell values, the `canDelete`/`canSeeGiftActivity` row logic (section 7) and the bar rule (section 8: `canPurchase` and not archived and Available or Partial; today it is `canPurchase` alone). Priority text becomes the word only.
- `PurchaseRowState` loses `purchaserName` (privacy, section 2).
- `ItemPurchaseRow`: becomes the purchase row of section 6 with the shipping and Wrapped pills.
- `StatusPill`: item-status pills are retired from this screen (the sentence carries the state); the shared pill component from List detail is used for shipping and Wrapped.
- The `confirmationDialog` for Delete item becomes the destructive sheet of section 7.
- `ManagePurchaseView`: rebuilt to section 9. Leaving with unsaved edits asks first.

## 15. Open questions and data asks

1. **Shipping endpoint and NOT_TRACKED.** `client-guide.md` section 7.7 lists four statuses including NOT_TRACKED; the route's request enum for `PATCH /purchases/{id}/shipping` lists only NOT_SHIPPED, SHIPPED and DELIVERED. If the endpoint rejects NOT_TRACKED, the radio group cannot offer "Not tracked" as a way to go back. The agent should check the generated client and say what the server does; this is an API-team question if they differ.
2. **Per-purchase `wrapped`** is in revision 51 and not surfaced on iOS yet (open since the List detail handoff). Needed for the Wrapped pill and the switch.
3. **Purchase date.** The "Purchased" row and the meta line need a purchase date field in the purchase response; confirm which field (created or purchased).
4. **"Added by" for a Surprise item.** The prototype shows "You" or "A family member". Confirm whether the item response carries who added it, and whether showing the member's real name to other members who can see surprises is wanted. Brian.
5. **Unsaved changes in Manage purchase.** This spec asks before discarding unsaved Shipping or Notes edits (section 9). The prototype discards silently. Brian to confirm.
6. **Archived lists.** Edit and Delete hidden, Manage purchase kept (section 11). The prototype asked whether the app should hide Edit and Delete there. Brian to confirm the split.
7. **Edit entry points.** The header pencil and the Edit item row do the same thing. Both are kept for reach (top of screen and end of scroll). Say if one should go.
8. **WANTED cell colour.** Neutral in this spec (the prototype used the shipping colour). The prototype needs the same correction.
9. **Blind co-owner sentence** (rule 2) is new, like List detail rule 0; confirm "Manage this item." is acceptable for a co-owner who cannot see gift activity.
10. **Image hero.** Aspect ratio and fill under the IMG1 rules are the agent's call within the existing thumbnail validation; the spec only fixes the placeholder and its caption.

## 16. Identifiers (for tests)

Item detail: `item.header`, `item.back`, `item.edit`, `item.title`, `item.list`, `item.chip`, `item.sentence`, `item.stat.wanted`, `item.stat.bought`, `item.stat.paid`, `item.banner.stale`, `item.banner.retry`, `item.hero`, `item.description`, `item.row.price`, `item.row.quantity`, `item.row.priority`, `item.row.link`, `item.row.addedBy`, `item.row.updated`, `item.purchases`, `item.purchase.<purchaseId>`, `item.manage.edit`, `item.manage.delete`, `item.manage.deleteExplained`, `item.bar.record`, `item.gone`, `item.gone.back`, `item.delete.sheet`, `item.delete.confirm`, `item.delete.cancel`, `item.toast`.

Manage purchase: `purchase.header`, `purchase.back`, `purchase.sentence`, `purchase.details`, `purchase.ship.notTracked`, `purchase.ship.notShipped`, `purchase.ship.shipped`, `purchase.ship.delivered`, `purchase.tracking`, `purchase.ship.save`, `purchase.wrapped`, `purchase.notes`, `purchase.notes.save`, `purchase.delete`, `purchase.delete.sheet`, `purchase.delete.confirm`, `purchase.delete.cancel`, `purchase.discard.sheet`, `purchase.discard.confirm`, `purchase.discard.keep`, `purchase.banner`, `purchase.toast`.

As in List detail, the sentence element's label carries the chip words, so the chip and pills are drawn but are not separate accessibility elements; tests assert their words in the sentence label and in the purchase row label.

## 17. Icons (SF Symbols, to verify in the SF Symbols app)

back `chevron.left`; edit `pencil`; gift `gift`; surprise `sparkles`; calm `checkmark.circle`; check `checkmark`; alert `exclamationmark.circle`; warn `exclamationmark.triangle`; archived `clock`; Record purchase `cart`; your purchases `bag`; spent `wallet.bifold`; shipping `box.truck`; wrapped `gift`; delete `trash`; link `arrow.up.right.square`; image placeholder `photo`; chevron `chevron.right`; snowflake motif `snowflake`; priority glyph: three capsules drawn in SwiftUI (no SF Symbol match), scaling with Dynamic Type and followed by the word.
