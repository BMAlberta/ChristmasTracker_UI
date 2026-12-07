# iOS spec 02: List detail

Status: draft v1.2, 2026-12-05, from the design chat (v1.2 resolves the POLISH1 handoff and screenshot review, sections 16 and 17; v1.1 resolved the LST1 handoff questions, section 15; v1 was 2026-11-29). Prototype: https://claude.ai/artifact/3696c0af-e130-4050-93ad-464a370f8904 (scenario IDs below match the prototype's scenario switcher). Shared values (type, colour, radii, components) are in `Docs/design/ios-design-language.md` and are not repeated here. The Dashboard spec is `Docs/design/ios-spec-01-dashboard.md`; this screen is where its cards lead. Test approach is `Docs/process/ios-ui-testing-proposal.md` (proposal, not yet approved by the orchestrator).

The iOS orchestrator chat turns this into packages. Nothing here changes the API or the capability model. Where the spec needs data the API may not give, it is listed in section 12.

This is the working copy. From 2026-11-29 the repo copy in `Docs/design/` is where specs are updated.

---

## 1. Purpose and entry

One list, for one person. It answers "what is on this list, what is left for me to buy, and where am I against the budget?" for someone who can shop, and "what is on my list?" for the person it is for. It is where purchases are started (the Buy button) and where list settings and members are reached (the menu).

Entry: a card or row on the Dashboard; the contextual link "List" from Purchases. Exits: back to Lists; an item to Item detail (Item spec); the plus button to Add item (Forms spec); the Buy button to the Record purchase sheet (section 8); the menu to Edit list (Forms spec), Members (section 9), Archive, Leave.

## 2. What decides what you see

Visibility and actions come from capability flags, never from a role. The prototype uses short flag names; the API names are to be confirmed against the contract (section 12).

| Prototype flag | Meaning | Expected API flag |
|---|---|---|
| `recipient` | The list is yours (you are the person it is for) | `isRecipient` |
| `gift` | You may see gift activity: who bought what, surprises, counts | derived from `canPurchase` and not `isRecipient`, or a dedicated flag (to confirm) |
| `buy` | You may record purchases | `canPurchase` |
| `add` | You may add items | to confirm |
| `offAdd` | Your add action adds a surprise (hidden from the recipient) | to confirm |
| `offSee` | You may see surprises | to confirm |
| `editList` | You may edit the list and manage members | `canEditList` |
| `members` | You may see and manage the member list | to confirm |
| `coOwner` | You are a co-owner of a list someone else owns | to confirm |

Four resulting views:

| View | Who | What they see |
|---|---|---|
| Shopper | Owner or co-owner who is not the recipient | Everything: three groups (Still to buy, Bought, Surprises), cells, pills, Buy buttons |
| Member | Family member who can add surprises | Same groups; no list editing; the plus button adds a surprise |
| Recipient (blind) | The person the list is for | One flat list titled YOUR ITEMS. Every item looks available. No counts, no pills, no cells, no hint that anything is hidden |
| Viewer | Read-only follower | Flat list titled ITEMS, same blindness, no actions |

**Privacy (built in, not optional):** the blind views (recipient and viewer) never receive or render purchase state, counts, spend, who bought, or surprises. No copy, icon, empty slot or accessibility label hints that something is hidden. Purchase data is only ever yours: "Already bought" says nothing about who, and the server never says who.

## 3. Layout, top to bottom

1. **Header** (brand green gradient, rounded bottom, motif): nav row, title block, divider, optional tone chip, state sentence, optional stat cells.
2. **Stale banner** (only when a refresh failed): "Couldn't update. Showing saved data." with Retry.
3. **Item groups** (section 5), each with a header label, the item view switch on the first one.
4. Tab bar stays visible (Lists tab selected). Pull to refresh.

## 4. Header

### 4.1 Nav row
Back (44pt circle, "Back to Lists"); menu (44pt circle, "List actions", shown when the user has any menu action); plus (44pt circle, "Add item", or "Add a surprise gift" when `offAdd`; hidden on archived lists and when `add` is false).

### 4.2 Title block
Avatar tile with the person's initial in their hue (your own list: brand green and a gift icon in the empty state), the list title, and one meta line:
- Recipient: "Your list · Shared with N" or "Your list · Not shared yet".
- Everyone else: "For NAME · YEAR · VISIBILITY · N members". Co-owners see "Owned by OWNER" in place of the visibility and member count.

### 4.3 State sentence
About this list only. First matching rule wins:

| # | Condition | Tone and chip | Headline | Supporting line |
|---|---|---|---|---|
| 1 | You are the recipient, items exist | none | Add anything you'd like | Edit it any time. |
| 2 | You are the recipient, no items | none | Start your list | Add things you'd like to receive. |
| 3 | Viewer | none | You're following this list | Take a look at what's on it. |
| 4 | No items, you can add | none (chip "Archived" if archived) | No items yet | Add the first item to get started. |
| 5 | No items, you cannot add | same | No items yet | Nothing has been added yet. |
| 6 | Current-year list, a limit exists and spend is over it | alert, "Over budget" | You're $X over budget for NAME | The limit is $L and you've spent $S. |
| 7 | Archived | neutral chip "Archived", clock | This list is archived | It's read-only now. You can still look through it. |
| 8 | Nothing left to buy | calm, "All bought" | Everything's bought | "All N items on NAME's list are covered." With one item: "The only item on NAME's list is covered." |
| 9 | Current-year list, spend is 90% or more of the limit | warn, "Near limit" | You've used N% of NAME's budget | $X left. |
| 10 | Otherwise | none | N items still open (singular: "1 item still open") | Highest priority: ITEM NAME |

**Rule 0, blind co-owner (not in the prototype; approved by Brian 2026-12-01, decision D3):** the viewer is not the recipient, cannot see gift activity, can create items or edit the list, and the list is not empty. No tone, no chip. Headline "Add items to NAME's list", supporting line "Manage this list." An empty list for this viewer uses rule 4 or 5.

The sentence in rule 10 names the top-priority open item, so it never repeats the cells. Tone is never colour alone: the chip carries an icon and words. **Year rule (consistent with the Dashboard):** limits, Over budget and Near limit apply to current-year lists only; an older-year list shows no limit state and its spend cell shows the amount without a limit.

### 4.4 Stat cells
Shown for shoppers and members when items exist; not shown for recipients, viewers or empty lists. Three cells, a stronger tint of each metric colour than on the Dashboard (26% light, 22% dark; numbers mixed 30% toward `text` so they pass):

| Cell | Value | Sub line | Colour |
|---|---|---|---|
| BOUGHT | items bought (purchased, wrapped, gifted) | "of N" | bought |
| BY YOU | items bought by you | "item" or "items" | bought |
| SPENT | what you spent on this list | "of $L" when a limit exists, otherwise "on this list" | spent |

Over the limit: the third cell's label is OVER BY, the value is the overage, the sub line is "limit $L", alert tone. At 90% or more: warn tone. Cells wrap to two rows at larger Dynamic Type.

## 5. Item groups

Sorted by priority (highest first), then name.

| Group | Contains | Header label |
|---|---|---|
| STILL TO BUY · n | Available and partly bought items you can see, not surprises | bag icon, person's hue |
| BOUGHT · n | Purchased, wrapped and gifted items, not surprises | check icon, bought colour |
| SURPRISES · n | Items added as surprises, any state | sparkle icon, surprise colour |

Under SURPRISES a note reads "NAME can't see these." Recipient and viewer views have one group (YOUR ITEMS or ITEMS) with no state. A group with no items is not shown.

**Item view:** a three-way control (Detailed, Compact in-store, Gallery images) on the first group's header. Icon-only, 44pt targets, each labelled, in a group labelled "Item view". It is remembered on the device and is separate from the Dashboard's list view. Switching keeps the scroll position.

### 5.1 Item row (Detailed and Compact)
Thumbnail tile (a gift icon until product images exist), name, a meta line (priority bars and word, price, "Qty n" when more than 1), then the pill. In Compact the pill sits on the meta line. The row is one button to Item detail. When the user can buy and the item is open or partly bought, a trailing circular Buy button replaces the chevron.

### 5.2 Gallery card
Image tile (icon placeholder until product images exist), name, meta line, pill, Buy button when allowed. Two columns; one column at large Dynamic Type.

### 5.3 Pills (shoppers and members only)

| Item state | Pill | Row style |
|---|---|---|
| Available | none | normal |
| Partly bought | outlined: "n of m bought" | normal, Buy button stays |
| Bought by you | green tint, check: "Bought by you" | normal |
| Bought by someone else | neutral, check: "Already bought" | dimmed name, no strikethrough |
| Surprise | dashed outline, sparkle: "Surprise" (shown alongside the state pill) | normal |
| Wrapped | cocoa tint, gift icon: "Wrapped" | normal |
| Gifted | gold fill behind dark text, check: "Gifted" | normal |

Wrapped and Gifted are reserved: version 1 never sets them, but the rows are designed. Pill text is always `text`; the tint carries the colour. Recipients and viewers get no pills at all.

### 5.4 Priority
Three-bar glyph in the person's hue plus the word (High, Medium, Low). The map from the API's priority (1 highest to 10 lowest) is 1 to 3 High, 4 to 6 Medium, 7 to 10 Low (decided by Brian 2026-12-01, matching the web app; the earlier provisional 4 to 7 Medium is retired). The Add and Edit item forms say "1 = highest priority" (fixed in LST1-10).

## 6. List actions menu

A sheet, "List actions", rows shown by flag:

| Row | Shown when | Notes |
|---|---|---|
| Edit list | `editList` | Opens the Edit list form (Forms spec) |
| Members | `members`, or you can see the member count | Opens the Members sheet (section 9) |
| Purchases on this list | you can buy on this list | **New, not in the prototype.** Opens Purchases filtered to this list (design language, section 6). Needs drawing before build |
| Archive list | `editList` and the list is not archived | Destructive style. Opens the destructive confirmation sheet (Forms spec) naming the list, saying it becomes read-only and that recorded purchases still count toward spend and budget (exact copy: section 15 item 1). The server has no restore, so the sheet also says it can't be undone |
| Leave list | not `editList` and not the recipient | Destructive style. Confirmation sheet |

There is no Restore on an archived list. Archiving, previously a swipe on the Dashboard, is done only here.

## 7. States

| State | Behaviour |
|---|---|
| Loading | Header skeleton (title block, sentence), three skeleton groups. VoiceOver: busy. Reduce Motion: static |
| Empty, can add | Tinted gift tile, "No items yet", "Add the first item to NAME's list.", primary button "Add the first item" ("Add a surprise gift" for `offAdd`) |
| Empty, recipient | "Start your list" sentence; empty card "No items yet" with "Add things you'd like to receive." and the add button |
| Empty, cannot add | "Nothing here yet", "Items will show up here when someone adds them." No button |
| Stale | Banner with Retry; content stays; Retry refreshes and shows "Updated just now" |
| Archived | Chip "Archived", no plus, no Buy buttons, no add button in the empty state, read-only. Items still open to Item detail |
| Error with no cache | Standard error card with retry (design language 5.12) |

## 8. Record purchase (quick path from the Buy button)

A sheet over the list, so a purchase can be recorded in the store without opening the item. The fuller purchase form (store, order number, tracking, notes, edit) belongs to Item detail and the Forms spec; this sheet is the short path and must produce the same purchase.

- Header "Record purchase", the item (thumbnail, name, "Expected $P" or "Wanted n · k still open").
- Card: Quantity stepper (minimum 1, announced live), Total cost field (decimal keyboard, "$" prefix), and a disclosure "Store, order number and notes" that reveals optional Store name, Confirmation number, Tracking number, Notes.
- Primary button at the bottom. Disabled until a positive cost is entered, and says "Enter the total cost" while disabled, "Record purchase" when ready. Cancel is a secondary text button.
- If the quantity is above what is still open, an inline note says "That's more than the k still open. You can still record it." (with nothing open: "That's more than what's still open. You can still record it.", never a zero count) and recording is allowed. It is a note, never a dialog (LST1-8 correction: D9).
- **Budget check:** the second step is driven by the SERVER, not by the client (LST1-8 correction: the first version of this spec predicted it from the list's limit, spend and cost, which is wrong: the server also checks the total budget and binds its confirmation to the amount and the buyer's spend). The primary button always sends the purchase. Only when the server answers `confirmation_required` does the same sheet show a second step: title "Check your budget" and one alert panel per warning the server returned, recipient level first, then total. A recipient-level panel reads "This puts you $X over budget for NAME" (NAME is the warning's own recipient name, else the list's recipient); a total-level panel reads "This puts you $X over your total budget". Each panel has the detail line "The limit is $L. You've spent $S so far and this purchase is $C." (the warning's own numbers). Primary "Record anyway" (cranberry fill: a second named exception to the design language rule, after the destructive confirmation sheet), secondary "Change the amount", which returns to the form with every value kept. Nothing is recorded until "Record anyway". A confirmation that expires (4 minutes 30 seconds) shows the plain expired notice with one button back to editing.
- On success: the sheet closes, the item and header update in place (bought count, by you, spent, pill, group), scroll position is kept, and a toast says "Purchase recorded". Errors are shown in the sheet with the standard banner, never a toast.

## 9. Members sheet

Title "Members", subtitle the list title. A card of rows, each with the person's avatar in their hue, the name and the role (Owner, Co-owner, Member).
- Owner row, Co-owner row, then members.
- A user who can edit sees a "Remove" button on each regular member's row, labelled "Remove NAME" (it exists today; decided "keep both" in Gate 1 D10, 2026-12-04).
- The owner (and any user who can edit) sees a "Remove" button on the co-owner row, labelled "Remove NAME as co-owner". Edit list keeps its own Remove co-owner as well. A co-owner viewing the sheet sees no Remove button and the note "Only the owner can remove a co-owner."
- "Add a member" primary button for users who can edit; "Close" secondary.
- Viewers do not get this sheet.
- Only active members are listed. The API produces no pending invites (INVITED is reserved), so nothing about invitations is drawn.

Removing a co-owner and adding a member are Forms and Members flows; this sheet only reaches them.

## 10. Accessibility

- The header sentence (headline, supporting line, tone chip) is one VoiceOver element.
- Each item row or card is one element whose label is "NAME. PRIORITY priority. PRICE." followed, for shoppers and members, by "Surprise." when it is one and the state words ("Available", "n of m bought", "Bought by you", "Already bought", "Wrapped", "Gifted"). Recipients and viewers get no state words.
- The Buy button is a separate element: "Record purchase of NAME".
- Group headers are headings. The item view switch is a labelled group of three buttons with a pressed state.
- Targets at least 44pt; rows at least 64pt. Dynamic Type to the largest accessibility size without truncation: cells reflow, gallery drops to one column.
- Status is words plus icon; no state is colour only, including the surprise pill (dashed outline, sparkle and the word).

## 11. Test scenarios

Lanes as in the Dashboard spec: **Mock** (existing mock mode, no server), **Fixture** (named scenario fed to the mock stores), **E2E** (real E2E instance, seeded persona read-only or throwaway user). The first lane listed is the default. The foundation package decides the final lane for each.

| ID | Prototype scenario | Given | Then | Lane |
|---|---|---|---|---|
| LST-1 | shopper | Owner who is not the recipient, mixed item states | Three groups in order; rule 10 sentence names the top-priority open item; three cells; pills and Buy buttons | Mock or E2E |
| LST-2 | near | Spend 90% or more of the limit, current year | Warn chip and cell; rule 9 sentence | Fixture |
| LST-3 | over | Spend over the limit, current year | Alert chip, rule 6 sentence; third cell OVER BY | Fixture |
| LST-4 | done | Everything bought | Calm chip "All bought"; no STILL TO BUY group; no Buy buttons | Fixture |
| LST-5 | co-owner | Co-owner of someone else's list | Meta line "Owned by NAME"; Members sheet has no Remove and shows the owner-only note | Fixture |
| LST-6 | member | Family member | Plus says "Add a surprise gift"; no Edit list in the menu | Fixture |
| LST-7 | recipient | Blind recipient | Flat YOUR ITEMS list; no pills, cells, counts or Buy buttons; accessibility tree has no state words | Mock or E2E |
| LST-8 | viewer | Read-only follower | Flat ITEMS list; no plus; the menu holds only Leave list; rule 3 sentence | Fixture |
| LST-9 | archived | Archived list | Chip "Archived"; no plus or Buy; no Restore in the menu; no limit state | Fixture |
| LST-10 | empty | Empty list, can add | "No items yet" card with "Add the first item" | Mock |
| LST-11 | empty recipient | Empty list, recipient | "Start your list" sentence; empty card | Mock |
| LST-12 | states | One of every item state | Each pill and row style renders; Wrapped and Gifted included | Fixture |
| LST-13 | stale | Refresh fails with cached data | Banner with Retry; data kept; Retry clears it | Fixture |
| LST-14 | loading | Request held | Skeletons; busy label; then content | Fixture |
| LST-15 | item view | Detailed view | Switch to Compact then Gallery; choice persists after relaunch; scroll kept | Mock |
| LST-16 | buy | Open item, shopper | Buy opens the sheet; button disabled with "Enter the total cost" until a cost is typed; recording updates cells, pill, group and shows "Purchase recorded" | Mock; E2E (lane B) for the real purchase |
| LST-17 | buy over budget | Cost would exceed the limit | Second step "Check your budget" with "Record anyway" and "Change the amount"; "Change the amount" returns to the form with values kept | Fixture |
| LST-18 | buy partial | Quantity 2 of 3 | Pill "2 of 3 bought", Buy button remains, item stays in STILL TO BUY | Mock |
| LST-19 | menu by flag | Each of shopper, member, co-owner, viewer | Menu rows match section 6 | Fixture |
| LST-20 | archive | Owner opens Archive list | Destructive sheet names the list and uses the section 15 item 1 copy (read-only, purchases still count, can't be undone); cancel changes nothing | Fixture |
| LST-21 | privacy | Recipient and viewer lists | No purchase state, spend, who bought or surprise text anywhere in the accessibility tree; no empty slot hints | Mock or E2E |
| LST-22 | priority | Items with priorities 1, 4, 8 | High, Medium, Low words and matching bars; sort order High first | Mock |
| LST-23 | large text | Largest Dynamic Type, light and dark | Cells reflow; gallery one column; no truncation; accessibility audit passes | Fixture |
| LST-24 | older year | Archived or past-year list with a limit | No Over budget or Near limit; spend cell without limit | Fixture |
| LST-25 | rejected cost | Record purchase sheet open | "1,234.50" is accepted; "abc" shows "Enter an amount like 24.99"; 1000000 shows "Enter an amount under $1,000,000"; the button label stays "Enter the total cost" until valid | Mock |

Component snapshots (shared parts used here): item row (Detailed, Compact), gallery card, each pill, stat cell (normal, warn, alert), group header, banner, members row.

## 12. Open questions and data asks

1. **Flag names.** Confirm the API flags behind `gift`, `add`, `offAdd`, `offSee`, `members` and `coOwner`, and whether any must be derived on the client.
2. **Per-item "mine".** The BY YOU cell and "Bought by you" need per-item purchase counts for the caller. Per-purchase `wrapped` in the list response is already an open ask.
3. **Item permissions on archived lists.** `canEdit` and `canDelete` should be false on archived lists (already an ask).
4. **Priority map.** Decided 2026-12-01: 1 to 3 High, 4 to 6 Medium, 7 to 10 Low (1 is highest). Closed.
5. **Product images** for the Gallery view and thumbnails; until then an icon placeholder.
6. **Menu row "Purchases on this list"** is new; it needs drawing in the prototype before the build.
7. **Surprise colour.** The prototype uses the Violet hue for the Surprise group label and pill. Violet is also the eighth person hue, so under the design language usage rule the surprise colour is now its own token with Violet's value (see design language 3.3); it is always shown with a dashed outline, the sparkle and the word.
8. **Sort order.** Priority then name is assumed. Confirm it should not also take the item's added date into account.
9. **Over-limit rule on older-year lists** follows the Dashboard year rule (no limit state). Confirm.
10. **Archive confirmation copy** and the Leave list confirmation are in the Forms spec; this spec only names them.
11. **Prototype hue chips.** The prototype's person-colour picker has nine entries (brand green plus eight) named Blue, Cocoa, Teal, Plum, Moss, Indigo, Slate, Orchid. In the design language, Moss is Olive and Orchid is Violet. The picker is a design tool, not an app feature.

## 13. Identifiers (for tests)

`list.header`, `list.back`, `list.menu`, `list.add`, `list.title`, `list.meta`, `list.chip`, `list.sentence`, `list.stat.bought`, `list.stat.byYou`, `list.stat.spent`, `list.banner.stale`, `list.banner.retry`, `list.itemView.detailed`, `list.itemView.compact`, `list.itemView.gallery`, `list.group.open`, `list.group.bought`, `list.group.surprises`, `list.group.items`, `list.item.<itemId>`, `list.item.<itemId>.pill`, `list.item.<itemId>.buy`, `list.empty`, `list.empty.add`, `menu.edit`, `menu.members`, `menu.purchases`, `menu.archive`, `menu.leave`, `members.row.<personId>`, `members.remove`, `members.add`, `buy.sheet`, `buy.quantity`, `buy.cost`, `buy.more`, `buy.submit`, `buy.cancel`, `buy.warn.confirm`, `buy.warn.change`, and (LST1-8) `buy.banner` (the in-sheet error banner), `buy.note` (the over-purchase note), `buy.warn.title`, `buy.warn.block` (one per warning), `buy.store`, `buy.confirmation`, `buy.tracking`, `buy.notes` and `toast` (the "Purchase recorded" toast).

**Not queryable (LST1-6b, spec 10 wins):** `list.chip` and `list.item.<itemId>.pill` are not accessibility elements. Section 10 makes the header sentence one element (its label includes the tone chip words) and each item row one element (its label includes the state words), so the chip tag and the pills are drawn but hidden from VoiceOver. Tests assert the chip words in the `list.sentence` label and the state words in the `list.item.<itemId>` label.

## 14. Icons (SF Symbols, to verify in the SF Symbols app)

back `chevron.left`; menu `ellipsis`; add `plus`; gift `gift`; surprise `sparkles`; check `checkmark`; calm `checkmark.circle`; alert `exclamationmark.circle`; warn `exclamationmark.triangle`; archived `clock`; buy and Record purchase `cart` (the prototype's bag; `bag` is the alternative); spent `wallet.bifold`; by you `person`; members `person.2`; edit `pencil`; archive `archivebox`; leave `rectangle.portrait.and.arrow.right`; purchases link `bag`; item views: Detailed `rectangle.grid.1x2`, Compact `list.bullet`, Gallery `square.grid.2x2` (changed 2026-12-04 so Detailed means the same glyph as on the Dashboard); snowflake motif `snowflake`; chevron `chevron.right`; stepper `minus` and `plus`. **No SF Symbol match:** the three-bar priority glyph (draw as three capsules in SwiftUI; it must scale with Dynamic Type and carry the word beside it).

## 15. Decisions from the LST1 handoff (2026-12-04)

From `Docs/handoffs/2026-12-04-ios-to-brian-lst1.md`, "Decisions for the design chat". Numbers match that list. Items marked **Brian** need a product call and are open.

1. **Archive and Leave wording.** Archive: "NAME's list becomes read-only. Items stay, and purchases already recorded still count toward your spend and budget. This can't be undone." (Confirmed by the API team 2026-12-04: the stats query filters on purchaser and list year only, so archived lists still count; it is per buyer, hence "your". The earlier "nothing can be added or changed" is dropped because the server still accepts purchases on an archived list, L16; the app hides Buy by its own decision.) Leave: keep the agent's wording ("You will lose access to this list. To get back in, someone has to add you again."). Drop "What is already on it stays."
2. **"Record anyway".** Stays a cranberry fill: it confirms going over budget, which is what cranberry means. Design language 5.6 now lists it as the one non-destructive use, and the exemption is a named variant of the shared button, not a file exception. No destructive VoiceOver role (it deletes nothing). Label "Record anyway", hint "This puts you $X over budget for NAME."
3. **Rejected cost.** The parser accepts the locale's grouping separator ("1,234.50"). The maximum is $999,999.99. After the field loses focus, or when the person taps the disabled button, an inline error appears under the field (icon plus text, `text` colour): "Enter an amount like 24.99" for text it cannot read, "Enter an amount under $1,000,000" for too large. The button label stays "Enter the total cost" until the amount is valid. New scenario LST-25.
4. **Pending invites and per-member Remove.** Pending invites: the API does not produce them (INVITED is reserved; adding a member makes them ACTIVE at once), so the Members sheet shows active members only and no "Invited" tag is built. If invitations arrive they come as an additive contract change. Per-member Remove: closed as asked in Gate 1 D10 ("keep both"): the Members sheet keeps Remove for regular members (it exists today) and Remove co-owner on the co-owner row, and Edit list keeps Remove co-owner too. Section 9 is updated to draw the regular-member Remove.
5. **Polish.**
   - Round buttons (nav, Buy) scale with Dynamic Type but stop at 56pt.
   - Avatar tile aligns to the top of the title block (first line), not centred, when the title wraps.
   - Gallery cards in a row share the height of the tallest.
   - A wrapped meta line must not begin with "·": keep the separator with the item before it.
   - Small group tile (about 24pt) has an 8pt radius; design language 4 and 5.4 are corrected.
   - Wrapped and Already bought: the Wrapped pill uses a 22% cocoa tint with the gift icon so it differs from the neutral "Already bought". Deferred until Wrapped ships (version 1 never sets it).
   - A sentence with no tone uses the `gift` icon; the check is only for the calm tone (all bought). This also applies to the Dashboard (design language 5.1).
   - Item view glyphs: Detailed `rectangle.grid.1x2`, Compact `list.bullet`, Gallery `square.grid.2x2` (section 14).
   - Skeleton: no stat-cell row. Showing cells before the view kind is known would flash them for a blind recipient, which hints that something is hidden. The header height may change when content arrives; accepted.
   - Neutral and Archived chips: secondary background plus a 1pt line border, text `text`.
   - The budget step's spinner state while "Record anyway" is in flight is reviewed from the Screenshots plan.
6. **Blind co-owner and rule 8.** Rule 8 singular copy is fixed in the table. Rule 0 (blind co-owner, section 4.3) is already in this spec, approved by Brian on 2026-12-01 (D3). Keep "Add items to NAME's list" / "Manage this list." until Brian revisits it (backlog B-3). Any wording must not hint at hidden purchase activity.

## 16. Decisions from the POLISH1 handoff (2026-12-05)

From `Docs/handoffs/2026-12-05-ios-to-brian-polish1.md`. Numbers match its "Deviations and decisions" list unless noted.

1. **Accepted as built:** deviation 3 (Archive copy takes the recipient name), deviation 4 (only the neutral tone has the chip border; the quiet tone has none, as design language 5.5 says), deviation 5 (a revealed cost error stays armed, so typing "1000000" digit by digit does not flicker; a valid value hides it, an invalid one shows it again at once), deviation 7.
2. **Submit button (deviation 6):** dimmed but tappable is accepted. The label "Enter the total cost" plus the inline error carry the meaning for VoiceOver. Backlog follow-up: announce the error on every tap on the button and whenever the message changes, not only when it first appears.
3. **Currency in the too-large message:** the app is US dollars only for version 1, so the fixed text "$1,000,000" stays.
4. **Locales:** closed by Brian 2026-12-05: US only for launch. fr_FR and en_IN cost parsing is backlog for any later international release.
5. **Full-error centring (deviation 2):** about 39% from the top on screen; accepted.
6. **Quantity-only invalid tap:** closed by Brian 2026-12-05. Quantity is set only with the stepper (minimum 1, over-purchase allowed, section 8), so only the typed cost can be invalid. Non-issue.
7. **Spec contradiction:** fixed in v1.2 (section 6 Archive row and LST-20 now point at section 15 item 1).
8. **Gallery height (deviation 8):** real gallery views checked 2026-12-05, equal heights, fine. The preview and component gallery are not yet opened.

## 17. Decisions from the POLISH1 screenshot review (2026-12-05)

From `Docs/design/review-polish1-2026-12-05.md` and its POLISH2 addendum.

1. **Record purchase at accessibility sizes (R2).** The Record purchase and Cancel buttons stop being pinned and move to the end of the scroll content. The focused field and its inline error scroll fully into view above the keyboard. Cancel is also reachable by dismissing the sheet. Normal sizes keep the pinned buttons. Built and confirmed on screen.
2. **Pack (R1, R6).** typedCost shows the "abc" and "1000000" errors; the Dashboard accessibility 5 pack has scrolled frames. Done.
3. **Archive sheet (R4).** The detent fits the content at normal sizes. Done.
4. **Dark progress (R5).** Open segments and the legend's open swatch go lighter in dark mode. The step taken was too small (still about 1.3:1); take a larger step. The count text beside them stays the real carrier.
5. **Cost field at accessibility sizes (R8).** The "Total cost" label sits above the field and the field takes the full width, so seven digits never clip.
6. **Disabled submit text (R9).** The dimmed "Enter the total cost" label keeps at least 4.5:1 text contrast; only the fill is dimmed.
7. **Dashboard card chips at accessibility sizes (R7).** In the detailed card the chip stacks below the name and list title, which take the full width. Applies to every card chip.
8. **Tab bar (R3).** The collapse to a single circle when scrolled is system minimise-on-scroll behaviour; no change.

### POLISH3 decisions (2026-12-06)

9. **Open progress segments (R5):** accept 3:1 on the card (dark `#567B71`). It meets the 3:1 non-text minimum, and the "Bought n / Open n" legend and the "n of N" count carry the meaning. Confirm by eye on the Near dark frame; no quieter value unless it reads as too loud there.
10. **Dimmed submit (R9):** accept. The fill fades only to 0.75 (light) and 0.85 (dark) because the label must hold 4.5:1. The state is carried by the label ("Enter the total cost" or "Record purchase") and the inline error, never by the fill alone.
11. **Cost sheet keyboard (new, R10):** the decimal pad has no Return key, and at accessibility 5 the buttons sit under it. Add a keyboard toolbar "Done" that dismisses the keyboard (all sizes), and let a drag on the scroll content dismiss it interactively. Then the buttons are reachable without leaving the sheet.
12a. **Confirmed on the POLISH3 screenshots (2026-12-06):** R7 (the chip sits below the name at accessibility 5 on Near and Over, detailed, compact and rows), R8 ("$ 1000000" and "$ abc" read in full on a full-width field, light and dark), R9 (the dimmed label is readable), R5 (dark open segments are visible but quieter than bought; accepted). Still open: R10 (Done in the keyboard toolbar; at accessibility 5 the buttons are still under the number pad).
13. **Full pack review rules (2026-12-06, review file section "Full pack review"):**
    - F1 Members rows at accessibility sizes: avatar and name on top at full width; Remove becomes a full-width "Remove NAME" text button below. Names never break mid-word.
    - F2 Group headers: the label never breaks inside a word; "· n" stays attached to the word before it or drops to its own line.
    - F3 No cached items: banner "Couldn't load the items." with Retry; the card's "Pull down to try again" line is removed.
    - F4 Actions, Members, Leave and Edit list sheets use a detent that fits their content.
    - F5 "Retry" is the only retry label (the purchase error banner's "Try Again" changes).
    - F6 Compact: the state pill sits on the meta line; it wraps below only when it does not fit.
14. **Answers to the full pack review questions (Brian, 2026-12-06):**
    - Q1 Co-owner sees "Archive list": correct, it follows `editList`. No change.
    - Q2 Stale banner Dismiss: keep it. Spec 01 section 2 now lists Retry and Dismiss on the stale banner; spec 01 5.3 carries the Q4 tile rule.
    - Q3 Person hue: fixtures, not a bug. The hue is stable within a session and may change between launches. Note: design language 3.2 says the saved hue persists across sessions on the device; this answer differs. Decided 2026-12-06: follow design language 3.2. The hue is assigned client-side, saved on the device and persists across launches (POLISH6, F13).
    - Q4 Rows tone icon (decided 2026-12-06, was open): when a tag replaces the initial in a Dashboard Rows entry, the tile takes the tag's tone and not the person's hue. Warn: gold fill, dark icon (gold is never an icon on a light surface). Alert: cranberry tint, cranberry icon. The name beside it identifies the person. This keeps person hues for identity and tone colours for status in separate components (design language 3.2).
15. **POLISH4 review (2026-12-06):** R10 closed. The keyboard Done button shows above the number pad at default size and at accessibility 5, light and dark; after Done at accessibility 5 the Record purchase and Cancel buttons are in view. New R11 (Low to Medium): at accessibility 5 the two-line "Record purchase" label has no vertical padding (the "p" descender touches the pill's bottom edge) and its lines are left-aligned inside the pill. At accessibility sizes the primary button grows with its label: at least 14pt vertical padding above and below the text, minimum height as normal, label centred line by line. Applies to every primary button. Folded into POLISH5.
16. **POLISH5 review (2026-12-06, `43e130f`):** Confirmed on screen: F1 (Members rows stack at accessibility 5, "Remove NAME" full width, no mid-word breaks), F2 (SURPRISES and BOUGHT headers on one line), F3 (banner "Couldn't load the items.", no pull-down line), F4 (Actions and Members sheets fit their content), F8 (toast settled), R11 (padded, centred two-line primary button), Q4 Near limit tile (gold tint, dark icon). F6 accepted: the pill wraps below the meta line only because it does not fit beside it. Not in the pack, so not verified: F5, F7, the Over by tile.
    - F9 (Medium to Low): when there is no cached data, the error banner's Dismiss leaves a bare "Items unavailable" card with no visible retry. With no cached data the banner has Retry only and stays until a retry succeeds. Dismiss stays on the stale banner (data shown).
    - F10 (Low): the group header's icon tile scales to about 88pt at accessibility 5 and sits above the label. Cap it (about 44pt) and keep it on the label's line or above at that size.
    - F11 (Low): at accessibility 5 the Members avatar centres on a three-line name block. Top-align it (the B5 rule).
    - F12 (Low): at accessibility 5 the empty Record purchase sheet keeps "Total cost" beside the field, wrapped on two lines, while the typed state puts the label above. Use the label-above layout at accessibility sizes in both states.
17. **POLISH6 review (2026-12-06, merged `47dcc2f`, 21 frames):** Confirmed on screen: F9 (no cached items: banner "Couldn't load the items." with Retry only, light and accessibility 5; the bare card has no pull-down line), F10 (group tile about 44pt at accessibility 5, above the label, SURPRISES and BOUGHT on one line, light and dark), F11 (Members avatar top-aligned with the first name line, "Remove Casey Member" full width, no mid-word breaks), F12 ("Total cost" above a full-width field in the empty and typed states at accessibility 5; padded, centred two-line primary button; Done above the pad), V1 (purchase error banner reads Retry and Dismiss), V3 at normal size (Over by tile is a cranberry tint with a cranberry icon, light and dark). V2 accepted: the own-list gift tile fill is lifted in dark (about 1.15:1 against the header, so the tile edge is faint), the green gift icon carries it. V3 at accessibility 5: accepted (Brian, 2026-12-06). The Dashboard Rows view drops the avatar tile at accessibility sizes (`DashboardDenseEntryView.topLine`); the chip carries the tone with icon and text, so nothing is lost. F13: persistence already existed (`PersistedPersonHueAssigner`, saved per person, cleared at sign-out); the hue changes Brian saw were fixtures. The agent added a fixed seeded hue mapping for UI-test launches only (`UITestPersonHueSeed`). No decision needed. Handoff: `Docs/handoffs/2026-12-06-ios-to-brian-polish6.md`. Not checked by the agent: F11 with a three-line name (no fixture). New, Low: the List detail header avatar tile is about 112pt at accessibility 5 and takes a full row; cap it (about 72pt) or accept. Retry and Dismiss pills are a grey fill on the pink banner and read as disabled; check against design language 5.6 (secondary button).
18. **POLISH7 (2026-12-06, branch `feat/polish7-header-avatar`, a3df504, pack reviewed by the design chat, 8 frames):** G1 fixed and confirmed on screen (the tile is about 72pt, stacked above the title, in recipient and emptyRecipient, light and dark; nothing else moved): the List detail header avatar tile is capped at 72pt (`AppSize.headerAvatarMax`, optional `maxSize` on `AvatarTile`, identifier `list.header.avatar`); tests assert 40pt at the default size and at most 72pt at accessibility 5 for recipient and emptyRecipient. G2 checked, unchanged: banner Retry and Dismiss are the system `.bordered` style (grey fill, no border, 44pt), contrast 5.73:1 light and 3.44:1 dark (below 4.5:1, above the 3:1 large-text bar), which does not match design language 5.6 (surface fill, 1.5pt border, 54pt, radius 18) and reads as disabled. Decided (Brian, 2026-12-06; he also finds the pills too tall and the green on grey disabled-looking): the banner button, a compact variant of the 5.6 secondary (design language 5.6): surface fill, 1.5pt line border, `primary` label, 10pt vertical padding hugging the label (44pt minimum), one shared component for every banner. POLISH8.
19. **POLISH8 review (2026-12-06, branch `feat/polish8-banner-buttons`, `781b1f2`, 7 frames):** H1 confirmed (merged `b6daf48`) on screen. The shared banner button (`BannerButtonStyle`, design language 5.6) is a surface-fill pill with a 1.5pt border and a green label, about 42 to 44pt tall at the default size (was about 57pt), in the purchase error banner (light, dark, accessibility 5), the stale items banner (light, dark) and the Retry-only banner (light, dark). It no longer reads as disabled; the vertical gap is smaller. At accessibility 5 the pills stack, keep about 10pt of padding and grow with the label. Label contrast from the tests: 9.63:1 light, 4.79:1 dark (design language 5.6 corrected from 4.8 to 4.5 minimum). The 1.5pt border is faint on the pink banner in light mode; the white fill carries the shape. Accepted. Not framed: the Dashboard stale banner (DSH-10 has no screenshot scenario) and the forms banners; they use the same shared component, covered by the unit tests. Backlog: add a `dashStale` screenshot scenario. **List detail is complete** (spec 02 items 1 to 19 closed except Purchases on this list B-2 and the backlog items).
12. **Test hygiene:** the cost-row test ("label midY within the field's vertical extent") can pass vacuously. Assert instead that the field's width is at least 60% of the sheet width and that its top is below the label's bottom at accessibility sizes. The undiagnosed verify failure is a backlog item: capture the failing stage's output on the next occurrence.
