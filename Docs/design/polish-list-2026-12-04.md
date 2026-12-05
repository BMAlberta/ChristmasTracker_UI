# Design polish list for the orchestrator (DSH1 and LST1)

Date: 2026-12-04. From the design chat. This is a list of decided design changes to built screens, in one place, for the iOS orchestrator to turn into a polish package. It is not a prompt. Every item points to where the decision and its reasoning live; where this list and the source disagree, the source wins and the design chat should be told.

Order agreed with Brian on 2026-12-04: (1) Save Password fix in UI-test mode (not design; orchestrator), (2) this polish package, (3) run the Screenshots plan once, (4) design-chat review of the screenshots, (5) call the List detail category complete.

Nothing here changes the API or the capability model.

## A. Dashboard (from `review-dsh1-2026-12-01.md` and Dashboard spec v2.3 section 13)

| # | Change | Source |
|---|---|---|
| A1 | First tab label is "Lists" (built as "Dashboard"). Rename the label and any identifier or test that uses the old word | Dashboard spec 13, item 14 |
| A2 | Item progress bars use the bought colour (`m-bought`) for filled segments and the neutral line colour for open segments, on Detailed, Compact and Rows, light and dark. Person hue stays on the avatar tile and budget bars | Dashboard spec 13, item 15; design language 5.10 |
| A3 | Full-error state: put it in a scroll view with a bottom inset for the tab bar so Retry stays reachable at accessibility 5; add a UI test that Retry is hittable at that size | Review R1; design language 5.12 |
| A4 | Full-error state: centre the card optically (about 40% from the top of the content area) and make Retry 48pt tall, width hugging the label plus 24pt each side. One shared component, used by every screen | Review R4, R5; design language 5.12 |
| A5 | A sentence with no tone uses the `gift` icon. The check icon is only for the calm tone. Affects Dashboard sentences such as "You haven't bought anything yet" | Design language 5.1; List detail spec 15 item 5 |

## B. List detail (from List detail spec v1.1 section 15)

| # | Change | Source |
|---|---|---|
| B1 | Archive copy: "NAME's list becomes read-only. Items stay, and purchases already recorded still count toward your spend and budget. This can't be undone." Leave copy unchanged; drop "What is already on it stays." | 15 item 1 |
| B2 | "Record anyway" stays cranberry as a named variant of the shared button (not a one-file exemption); no destructive VoiceOver role; hint "This puts you $X over budget for NAME." | 15 item 2; design language 5.6 |
| B3 | Rejected cost: accept locale grouping ("1,234.50"), maximum $999,999.99, inline error after blur or on tapping the disabled button ("Enter an amount like 24.99" / "Enter an amount under $1,000,000"); button label stays "Enter the total cost" until valid. New scenario LST-25 | 15 item 3 |
| B4 | Round buttons (nav, Buy) scale with Dynamic Type but stop at 56pt | 15 item 5 |
| B5 | Avatar tile aligns to the top of the title block, not centred, when the title wraps | 15 item 5 |
| B6 | Gallery cards in a row share the height of the tallest | 15 item 5 |
| B7 | A wrapped meta line must not begin with "·": keep the separator with the item before it | 15 item 5 |
| B8 | Small group tile (about 24pt) uses an 8pt radius | 15 item 5; design language 4 |
| B9 | Item view glyphs: Detailed `rectangle.grid.1x2`, Compact `list.bullet`, Gallery `square.grid.2x2` | 15 item 5; spec 02 section 14 |
| B10 | Loading skeleton keeps no stat-cell row (privacy: no flash of cells for a blind recipient). The skeleton is already right; add a test so it stays that way | 15 item 5 |
| B11 | Neutral and Archived chips: secondary background, 1pt line border, text `text` | 15 item 5; design language 5.5 |
| B12 | Rule 8 with one item: "The only item on NAME's list is covered." | Spec 02 section 4.3 |
| B13 | Members sheet: Remove on each regular member's row (for users who can edit) alongside Remove co-owner on the co-owner row; Edit list keeps Remove co-owner. No pending invites drawn | Spec 02 section 9; 15 item 4 |

Deferred until Wrapped ships: the Wrapped pill's 22% cocoa tint (15 item 5).

## C. Not in this package

- Blind co-owner wording (rule 0) stays as built until Brian revisits it (backlog B-3).
- "Purchases on this list" menu row (backlog B-2) needs drawing first.
- Item detail and Manage purchase: spec 03 is drafted (`ios-spec-03-item-detail.md`) and has open questions for Brian before it is packaged.

## D. After the package

Run the Screenshots plan once (about 36 minutes) and send the zip to the design chat. The unreviewed DSH1 images (`dashAllBought`, `dashNear`, the other dark and accessibility variants) are reviewed in the same pass as the new LST1 packs (sheets, purchase flow, states).
