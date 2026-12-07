# iOS spec 01: Dashboard (Lists tab)

Status: draft v2.3, 2026-12-01, from the design chat (v2.3 applies the screenshot review: item progress bar colour and the Lists tab label, section 12 items 14 and 15; v2.1 resolved the DSH1 handoff questions, section 12; v2.2 corrects item 1 after the agent explained the scan; v2 was 2026-11-29). Brian's decisions of 2026-11-28 are applied: three stat cells; the over-budget sentence also fires when the total budget is exceeded. Decisions of 2026-11-29 from the implementing agent's questions are applied: no search, filter or swipe actions; co-owner tag; current-year rule; copy for viewer-only and archived-only users; countdown pill dates; Retry wording; progress as a value; the `dashOver` fixture. Prototype: https://claude.ai/artifact/Guj6G6son4T2bR587cPK9c (scenario IDs below match the prototype's scenario switcher where they exist). Shared values (type, colour, radii, components) are in `Docs/design/ios-design-language.md` and are not repeated here. Test approach is in `Docs/process/ios-ui-testing-proposal.md` (proposal, not yet approved by the orchestrator).

The iOS orchestrator chat turns this into packages. Nothing here changes the API or the capability model. Where the spec needs data the API may not give, it is listed in section 9.

---

## 1. Purpose and entry

The first screen after sign-in, in the Lists tab. It answers two questions at a glance: "where am I with my own shopping?" (header) and "which lists need me?" (sections). It is the home of list creation and the door to List detail.

Entry: cold launch after unlock or sign-in; tab bar Lists tab. Exits: tap a list to List detail; plus button to Create list (Forms spec); "Archived lists" link to the archived view; Stats tab for budget work.

**Not on this screen (decided 2026-11-29, Brian to confirm):** search, a filter menu, and swipe actions on cards or rows. A family has a handful of lists and the sections organise them. Archiving a list is done from List detail (its menu); the agent checks that it exists there before removing the swipe action. Existing tests that pin the swipe action (for example the destructive-tint scan) are retired with this stated reason.

## 2. Layout, top to bottom

1. **Header** (brand green gradient, rounded bottom, faint snowflake motif). Contains: countdown pill (left) and plus button (right); greeting "Hi, <first name>"; the state sentence (icon, headline, one supporting line, optional tone chip); stat cells.
2. **Stale banner** (only when a refresh failed): "Couldn't update. Showing saved data." with **Retry** (replaces the old "Try Again") and a Dismiss button (kept, decided 2026-12-06).
3. **Sections**, in this order, each shown only when it has lists:
   - SHOPPING FOR (carries the list view switch, section 5)
   - NOTHING LEFT TO BUY
   - YOUR LIST
   - FOLLOWING
   - "Archived lists (n)" link row, only when archived lists exist.
4. Tab bar (Lists, Stats, Profile). Pull to refresh.

## 3. Header

### 3.1 Countdown pill
Shown from 1 October through 25 December, local date, and hidden on every other day (decided 2026-11-29). Text:
- "N days to Christmas" with a snowflake, "1 day to Christmas" on 24 December.
- On 25 December: "Merry Christmas" (gold, with a gift icon), no count.
- From 26 December to 30 September: no pill. The sentence rules are not affected.

At 7 days or fewer (and on the day) the pill uses the gold fill with dark text and a clock icon, or the gift icon on the day (gold is only ever a fill behind dark text). The pill's accessibility label is the full phrase. A birthday variant ("12 days to Owen's birthday") needs an event-date field the API may not have (section 9); until then Christmas only. The date logic is a pure function of today's date, unit-tested, with the dates above as cases.

### 3.2 Plus button
44pt circle, label "Create list". Opens the Create list form.

### 3.3 State sentence
The sentence is about YOUR purchases and budget only. Open items on a list are shared, so they never drive it. Your own list never feeds it. "Your own list" means a list where the caller is the recipient (`isRecipient`). "A list you can buy on" means `canPurchase` and not `isRecipient`. First matching rule wins:

| # | Condition | Tone and chip | Headline | Supporting line |
|---|---|---|---|---|
| 1 | No lists at all (archived lists count as lists only for rule 3c) | none | Let's start your first list | Make a list for someone you're shopping for, or a wish list of your own. |
| 2 | No list you can buy on, you have a list of your own, and it is not shared | none | Invite family to your list | Share it so they can start shopping. Add more items any time. |
| 3 | No list you can buy on, you have a list of your own | none | Your list is ready | Add more items any time. |
| 3b | No list you can buy on, no list of your own, but you follow or co-own lists (viewer or `canEditList`) | none | Nothing to shop for yet | Lists you follow are below. |
| 3c | Only archived lists | none | Nothing active right now | Archived lists are linked below. Start a new list any time. |
| 4 | A person's limit is exceeded | alert, "Over budget" | You're $X over budget for NAME | NAME's limit is $L and you've spent $S. |
| 4b | The total budget is exceeded and no person's limit is | alert, "Over budget" | You're $X over your budget | You've spent $S of $T. |
| 5 | You have bought nothing | none | You haven't bought anything yet | Open a list when you're ready to shop. |
| 6 | Budget 90% or more used | warn, "Near limit" | You've used N% of your budget | $X left. |
| 7 | Budget set | none | $X left in your budget | You've spent $S of $T. |
| 8 | No budget | none | You've spent $S on N gifts | Set a budget in Stats to keep track. |

If more than one person is over their limit, rule 4 names the one who is over by the most. The four-cell variant's extra rules (all wrapped, gifts left to wrap) are deferred with that variant; they are not part of the first build.

Tone is never colour alone: the chip carries an icon and words, the cell carries the same tone. Over budget is cranberry; near limit and seven days or fewer are gold fills with dark text. Plurals follow the count ("1 gift", "2 gifts").

### 3.4 Stat cells
Tinted cell, caps label, number in the metric colour, small sub line. Three cells (decided 2026-11-28):

| Cell | Value | Sub line | Metric colour |
|---|---|---|---|
| BOUGHT | gifts you bought | "gift" or "gifts" | bought (green) |
| SPENT | total you spent | "this year" | spent (blue) |
| BUDGET LEFT | remaining | "of $T" | budget (plum) |

Budget cell states: no budget shows "BUDGET / None / Not set"; at 90% or more it takes the warn tone; over budget the label is BUDGET, the value is "-$X" and the sub line is "over $T" in the alert tone. Cells wrap to two rows at larger Dynamic Type; icon tiles show only when there is room.

Deferred: a four-cell variant (BOUGHT, TO WRAP, EN ROUTE, SPENT) is possible later. It needs wrapped and shipping counts, likely derivable from `GET /purchases` with the `wrapped` and `shippingStatus` filters and `meta.filteredCount`. Not built in the first pass.

## 4. Sections

Classification of each list (from the capability flags, never the role):

| Section | Rule |
|---|---|
| SHOPPING FOR | `canPurchase` and not `isRecipient` and at least one item still unbought; also lists with no items yet, shown as quiet entries "No items yet" |
| NOTHING LEFT TO BUY | `canPurchase`, not `isRecipient`, items exist and all are bought; quiet entry "All bought" with a check |
| YOUR LIST | `isRecipient`; quiet entry "Your list"; tag "Not shared yet" or "Shared with N" |
| FOLLOWING | not `isRecipient` and not `canPurchase`; quiet entry "For NAME"; tag "Co-owner" when `canEditList` is true, otherwise "Viewer" |

The FOLLOWING tag is the person's own status, from a capability flag. A co-owner who cannot purchase (for example a blind co-owner on a list for someone else's surprise) still sees no counts, progress or spend.

Privacy rules (built in, not optional):
- Your own list and FOLLOWING lists (viewer or co-owner) show no counts, no progress and no spend. Counts appear only where the caller can see gift activity.
- Purchase data is only ever yours.
- No copy hints that something is hidden.

Person identity: each person gets one of eight hues, assigned on the device and reused everywhere (design language 3.2). The initial is always shown, so colour never identifies a person alone. Your own list is brand green. If two lists you can buy on are for the same person, show the list title instead of the person's name.

## 5. List view setting

One setting with three options, switched in the SHOPPING FOR header: Detailed cards, Compact cards, Rows. Icon-only segmented control, 44pt targets, each with a VoiceOver label. Remembered on the device. Scroll position is kept when switching.

### 5.1 Detailed card
Avatar (initial), person name, list title, optional tag (top right). Three cells: ITEMS, BOUGHT (of N), and SPENT (of the person's limit) when a limit exists, otherwise BY YOU. Item progress: "ITEM PROGRESS n of m" with a chevron, a segmented bar (continuous bar above 16 items), and a legend "You n / Others n / Open n". The filled segments are the bought colour (`m-bought`, green), never the person's hue; open segments are the neutral line colour (decided 2026-12-01, section 12 item 15). The whole card is one button.

### 5.2 Compact card
Smaller avatar, name, one meta line ("n of m bought · k by you · $S of $L"), tag or chevron, segmented bar.

### 5.3 Rows
Grouped rows in one card per section: avatar (the tag's icon replaces the initial when a tag shows; that tile takes the tag's tone colour, not the person's hue: warn is a gold fill with a dark icon, alert is a cranberry tint with a cranberry icon, decided 2026-12-06), name, meta line, tag, chevron. In Detailed density the row adds the list title and the bar. At accessibility sizes the Rows view drops the tile altogether; the tag chip carries the tone with its icon and text (accepted 2026-12-06, built that way in `DashboardDenseEntryView`).

### 5.4 Tag, edge and the year rule
When the person has a limit: "Over by $X" (alert icon, cranberry tint, cranberry card edge) when spent exceeds the limit; "Near limit" (warn icon, gold fill, gold edge) at 90% or more; nothing otherwise. Text is always in the main text colour.

**Year rule (decided 2026-11-29):** tags, edges and spend figures use the current year only. A list from an earlier year shows no limit tag, no edge and no spend, and sits in its section like any other list.

## 6. States

| State | Behaviour |
|---|---|
| Loading | Header with skeleton blocks for sentence and cells, two skeleton cards. VoiceOver: busy. Reduce Motion: static. |
| Empty (no lists) | Rule 1 sentence, one primary button "Create a list". |
| Stale | Content stays; banner "Couldn't update. Showing saved data." with Retry; Retry refreshes and shows "Updated just now". |
| Archived present | Link row "Archived lists (n)" at the bottom of the scroll. |
| Error with no cache | Standard error card with retry (design language 5.12). |

## 7. Accessibility

- The header sentence is one VoiceOver element (headline, supporting line, tone chip).
- Each card or row is one element. Its label is "NAME. TITLE." and its accessibility value carries the numbers: "n of m bought, k by you, spent $S of $L". The segmented bar is hidden from VoiceOver (decided 2026-11-29; SwiftUI has no min, max and now, so the value replaces the web prototype's progress bar). Own and FOLLOWING entries have a label and the relationship only, with no value.
- Targets at least 44pt; rows at least 64pt. Dynamic Type to the largest accessibility size without truncation: stat cells reflow, cards grow.
- Status is words plus icon; no state is colour only.

## 8. Test scenarios

Lanes: **Mock** = the app in its existing mock mode (`API_MODE` mock, deterministic seed data in `MockData` and the mock repositories, no server needed); **Fixture** = a debug launch argument that feeds the mock stores a named scenario, for states the mock's default data cannot show; **E2E** = real E2E API instance with a seeded persona (lane A, read only) or throwaway user (lane B). Where a scenario lists more than one lane, the first is the default; the others are used when the first cannot produce the state. Test names reuse these IDs. The foundation package decides the final lane for each (see testing proposal section 14).

| ID | Prototype scenario | Given | Then | Lane |
|---|---|---|---|---|
| DSH-1 | typical | Several lists, items bought, no budget problem | Sentence rule 7 or 8; three cells; Shopping For shows one card for each list you can buy on | Mock or E2E |
| DSH-2 | fresh | Nothing bought | Sentence rule 5; BOUGHT 0 | Fixture |
| DSH-3 | near | Budget 90% or more used; one person near limit | Warn chip and cell; Near limit tag on that person. No search, filter or swipe action exists on the screen | Fixture |
| DSH-4 | over | One person over limit | Alert chip, "You're $X over budget for NAME"; Over by tag; budget cell "-$X" | Fixture `dashOver`; E2E (Hank's budgets) for the real case |
| DSH-4b | over total | Total budget exceeded, no person over | Alert chip, "You're $X over your budget" | Fixture |
| DSH-5 | week | Seven days or fewer to Christmas | Countdown pill is gold with a clock | Fixture |
| DSH-6 | done | Everything bought | Lists under NOTHING LEFT TO BUY | Fixture |
| DSH-7 | mixed | Own, child, member, viewer lists and one archived | Sections appear in the order of section 2 and only when they have lists; viewer shows no counts; Archived link with count | Mock or E2E |
| DSH-8 | solo | Only your own list | Rule 2 or 3; no counts anywhere | E2E |
| DSH-9 | empty | No lists | Rule 1 sentence; Create a list button opens the form | E2E (lane B) |
| DSH-10 | stale | Refresh fails with cached data | Banner shown with "Retry"; data kept; Retry clears it | Fixture |
| DSH-11 | loading | Request held | Skeletons; busy label; then content | Fixture |
| DSH-12 | view switch | Detailed cards | Switch to Compact then Rows; selection persists after relaunch; scroll kept | Mock or E2E |
| DSH-13 | privacy | Own list and viewer list present | No counts, progress or purchase data in the accessibility tree for those entries | Mock or E2E |
| DSH-14 | large text | Largest Dynamic Type, light and dark | No truncation; cells reflow; accessibility audit passes | Fixture |
| DSH-15 | open | Tap a card | List detail opens for that list | Mock or E2E |
| DSH-16 | viewer only | No list you can buy on, no list of your own, one or more FOLLOWING lists | Rule 3b: "Nothing to shop for yet" / "Lists you follow are below." | Fixture |
| DSH-17 | archived only | Only archived lists | Rule 3c; Archived link with count; no sections | Fixture |
| DSH-18 | pill dates | Today is 30 Sep, 1 Oct, 24 Dec, 25 Dec, 26 Dec | No pill; "N days to Christmas"; "1 day to Christmas"; "Merry Christmas"; no pill | Unit test of the date function plus one Fixture |
| DSH-19 | co-owner | A FOLLOWING list where `canEditList` is true | Tag "Co-owner"; no counts, progress or spend; with the flag false the tag is "Viewer" | Fixture |
| DSH-20 | older year | A list from an earlier year with a limit | No tag, edge or spend on its card | Fixture |
| DSH-21 | accessibility value | A list you can buy on | Element label is "NAME. TITLE."; value reads the counts; the bar is not in the accessibility tree | Mock or E2E |

Component snapshots (shared parts used here): stat cell (normal, warn, alert), tag, list card (three densities), quiet entry, banner.

## 9. Open questions and data asks

Decided: three stat cells; over-budget sentence on total (2026-11-28). Agent questions 1 to 8 (2026-11-29), recorded above. Brian to confirm the removal of search, filter and swipe actions (section 1).

1. **Per-list spend and limit** come from the stats response (`spendByRecipient`) and the budget's per-person limits, matched to lists by recipient. Confirm the client can match them without a new field; per-list "bought by you" counts are still an open ask.
2. **Item counts per list** (total, bought) are shown only where the caller can see gift activity; confirm the list summary or detail carries them for the cards.
3. **Section order** inside SHOPPING FOR: the prototype keeps the order the API returns. Should it sort (for example, least left to buy first)?
4. **Birthday variant** needs an event date on the list; unknown whether the API has it.
5. **Archived lists** view is not designed here; confirm it reuses the Rows style.
6. **Home-screen setting storage:** the view choice is device-only in this spec. Confirm no server setting is wanted.

## 10. Identifiers (for tests)

The prefix is `dashboard.` (decided 2026-11-30; the first draft said `dash.`): `dashboard.header`, `dashboard.pill`, `dashboard.new`, `dashboard.sentence`, `dashboard.stat.bought`, `dashboard.stat.spent`, `dashboard.stat.budget`, `dashboard.banner.stale`, `dashboard.banner.retry`, `dashboard.viewSwitch.detailed`, `dashboard.viewSwitch.compact`, `dashboard.viewSwitch.rows`, `dashboard.section.shopping`, `dashboard.section.done`, `dashboard.section.own`, `dashboard.section.following`, `dashboard.card.<listId>`, `dashboard.row.<listId>`, `dashboard.tag.<listId>`, `dashboard.archived`.

## 11. Icons (SF Symbols, to verify in the SF Symbols app)

plus `plus`; gift `gift`; snowflake `snowflake`; countdown soon `clock`; calm `checkmark.circle`; alert `exclamationmark.circle`; warn `exclamationmark.triangle`; chevron `chevron.right`; wallet `wallet.bifold`; budget `chart.pie`; en route `box.truck`; viewer `person`; co-owner `person.2`; birthday `birthday.cake`; view switch: detailed `rectangle.grid.1x2`, compact `list.bullet.rectangle` or `rectangle.grid.1x2` with smaller metrics (pick when viewing), rows `list.bullet`. No icon here lacks a symbol.

## 12. Decisions from the DSH1 handoff (2026-11-30)

From `Docs/handoffs/2026-11-30-ios-to-brian-dsh1.md`. Numbers match that list.

1. **First-load error:** the design is the full-error state in design language 5.12 (tinted tile, bold line, one sentence, Retry), not a banner in a centered container. No Dashboard exception in the scan. For DSH1 the current build (banner in a centered container, which follows `LoadFailurePolicy`) is accepted as interim. The full-error state is built once in DesignSystem on top of the shared failure policy and rule 4 of the scan is changed once for every screen, in a small package that lands before List detail (which has the same state). The inline banner stays for the stale case (content shown).
2. **Header:** add the on-primary text colour token (design language 3.1 defines it) and build the gradient with the snowflake motif. Done before List detail, which shares the header.
3. **Legend and meta line:** "Bought n / Open n" with no "k by you" is accepted until the per-list bought-by-you counts exist (API ask). The spec text in 5.1 and 5.2 is the target.
4. **No density switch without a SHOPPING FOR section:** accepted. The switch only changes the cards in that section.
5. **Rows without an edge, tag icon in place of the initial:** accepted as designed. The name is always shown; the tag text is the state.
6. **Accessibility sizes:** the pill on its own row, wrapping at spaces, is accepted. The sentence may take several lines and push the stat cells below the fold: accepted, the header scrolls with the content and is never pinned or shortened. Compact and Rows dropping the avatar and chevron at accessibility sizes is accepted.
7. **"$X of $Y" must not split across lines:** use non-breaking spaces so the pair stays together. This is a defect to fix, not a decision.
8. **Spec text:** DSH-1 and DSH-7 are corrected above. The copy for viewer-only, archived-only, the countdown pill and the Christmas rules is final (decided 2026-11-29), not interim.
9. **Colours:** a gold tint for the warn tag and cell is accepted if the text on it passes 4.5:1. Indigo in dark mode is 4.57:1 (the earlier text said 4.7; corrected in the design language). The own-list initial in dark mode is 3.73:1, accepted because avatar initials are at least 16pt bold, which counts as large text (3:1). Tag radius is 10 as in the design language. The tag copy is "Over by $X" (the design language is corrected to match).
10. **Identifiers:** `dashboard.*` (section 10).
11. **View mode survives sign-out; hues are cleared at sign out:** accepted. The view mode is a device preference, not personal data.
12. **Mock list renamed "Guest Sample List":** accepted.
13. **One branch per story:** a process question for Brian, not a design one.

## 13. Decisions from the screenshot review (2026-12-01)

From `Docs/design/review-dsh1-2026-12-01.md`.

14. **Tab label:** the first tab is "Lists" (it was built as "Dashboard"). Rename the label and any identifier or test that uses the old word.
15. **Item progress bar colour:** `m-bought` green for filled segments on Detailed, Compact and Rows, light and dark. Person hue stays on the avatar tile and on budget bars. Reason: the first assigned hue (Blue) equals the Spent colour, so a blue item bar beside the SPENT figure read as money. Applies to List detail if it adds a progress bar.
