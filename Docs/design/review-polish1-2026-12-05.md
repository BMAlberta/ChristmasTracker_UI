# Review: POLISH1 screenshots (2026-12-05)

Source: `ct-shots-20261205.zip`, full matrix (light, dark, accessibility 5, accessibility 5 dark), 47 tests, 680 images, commit `bea0e3e` (dirty tree). Reviewer: design chat.

**Scope, stated plainly.** About 30 of the 680 images were opened, chosen to cover each polish item once in light, dark and accessibility 5. Not opened yet: loading skeleton (B10), Members sheets (B13), toast, in-flight, stale banner, items unavailable, empty states, the remaining Compact/Gallery accessibility frames, and the Dashboard "Over" scenarios. Nothing below says those are fine.

## Confirmed on screen

| Item | Seen in | Result |
|---|---|---|
| A1 "Lists" tab | every Dashboard and full-error frame | Label reads "Lists" |
| A2 bought colour | dashNear light and dark (item progress bars and legend swatch) | Filled segments and swatch are the bought green in both modes |
| A3 full-error scrolls | fullError dashboard and children, accessibility 5 | Content scrolls; Retry is reachable by scrolling (see R3) |
| A4 centring and 48pt Retry | fullError light and dark | Card centre sits about 39% from the top; Retry is a full-size pill |
| A5 gift icon | dashFresh, dashAllBought, List detail rule 10 | No-tone sentences use the gift icon; "Near limit" keeps the triangle |
| B1 Archive copy | archiveConfirmation light, dark, accessibility 5 | "Tommy D.'s list becomes read-only. Items stay, and purchases already recorded still count toward your spend and budget. This can't be undone." |
| B2 Record anyway | budgetCheck light, dark, accessibility 5 | Cranberry (light), softer cranberry with dark text (dark); "Change the amount" is the secondary |
| B4 round-button cap | List detail accessibility 5 | Nav circles are large but stop growing |
| B5 avatar top-aligned | stressGallery (wrapping title) | Avatar sits on the first line |
| B6 equal gallery heights | shopperGallery | Cards in a row share height; Buy buttons align at the bottom |
| B7 no leading "·" | shopperGallery meta lines | Wrapped lines start with the price, not a dot |
| B9 glyphs | shopper, archived | Detailed, Compact, Gallery show stacked rectangles, list, grid in that order |
| B11 chip border | archived light and dark | Archived chip has the neutral border; quiet chips have none |

## Findings

**R1 (High): the cost error (B3) was never captured.** `typedCost` light frames 01 to 05 are five copies of the same screen with a valid "20" typed. No frame shows "abc", "1000000", the inline error, or the button label while invalid. B3 is the one polish item with no visual evidence. Fix in the pack: add frames for "abc" (error "Enter an amount like 24.99") and "1000000" (error "Enter an amount under $1,000,000"), and drop the four duplicates.

**R2 (High): at accessibility 5 with the keyboard up, the Record purchase sheet hides the field being edited.** The Total cost label and field are clipped under the pinned Record purchase and Cancel buttons; only a strip of the form is visible. An inline error under the field would be off screen too, so R1's fix would not be visible at this size. Decision (spec 02 section 17): at accessibility sizes the buttons stop being pinned and move to the end of the scroll content, the focused field and its error scroll fully into view above the keyboard, and Cancel is also reachable by dismissing the sheet. Normal sizes are unchanged. Needs a package.

**R3 (Medium, accept with a check): full-error Retry starts partly under the tab bar (Dashboard) or below the fold (Children) at accessibility 5.** It is reachable by scroll, as design language 5.12 says, so no change. One thing to confirm: on Children the tab bar has shrunk to a single Profile circle, while on the Dashboard it is the full pill. If that is the system tab-bar minimise-on-scroll behaviour, it is fine; if the app sets it, it is inconsistent.

**R4 (Low): the Archive sheet is taller than its content at normal sizes.** About 45% of the sheet is empty below Cancel in light and dark. Fit the detent to the content, with the scroll behaviour it has now at accessibility sizes.

**R5 (Low): open progress segments and the "Open" legend swatch are very faint in dark mode** (dashNear dark). The count text carries the meaning, so this is not a blocker. Raise the dark line colour one step.

**R6 (Low, pack gap): the Dashboard accessibility 5 frames show only the header.** No card or row is visible at that size, so the card layouts there are untested by eye. Add a scrolled frame for each of the three views (only dashOver light has a "lower" frame).

## Decision

POLISH1 is not complete: R1 and R2 block calling the List detail category done. Everything else above is accepted as built.

---

# Addendum: POLISH2 screenshots (`polish2-shots.zip`, 2026-12-05 evening)

Opened: all 12 typedCost frames (light, dark, accessibility 5, accessibility 5 dark), the Archive sheet frames, the Dashboard accessibility 5 "lower" frames for dashNear, and the dark dashNear detailed frame. Not opened: the other Dashboard scenarios in the zip (dashFresh, dashOver, dashAllBought) beyond checking their file names.

| Finding | Result |
|---|---|
| R1 cost error | Fixed. "abc" shows "Enter an amount like 24.99", "1000000" shows "Enter an amount under $1,000,000", each with the dimmed "Enter the total cost" button; a valid "20" shows "Record purchase". Light and dark |
| R2 accessibility 5 sheet | Fixed. With the keyboard up, the Total cost field and the inline error are both fully visible; the buttons sit below in the scroll content |
| R3 tab bar | Answered: when a screen is scrolled at accessibility 5 the tab bar collapses to a single circle (the "lower" frames show it on the Dashboard too), so it is the system minimise-on-scroll behaviour, not an app setting |
| R4 Archive detent | Fixed in light and dark; accessibility 5 scrolls and both buttons are reachable |
| R5 dark open segments | Not fixed enough. Open segments and the legend swatch are still barely visible (about 1.3:1 against the card). Needs a bigger step |
| R6 accessibility 5 Dashboard | Frames now exist for detailed, compact and rows, and they exposed R7 below |

**R7 (High, new): at accessibility 5 the Dashboard detailed card breaks when it has a chip.** On dashNear the "Near limit" chip sits on top of the name: "Tommy D." and "Tommy's Wishes" are squeezed into a narrow column beside the avatar and wrap letter by letter ("my", "D.", "Wish", "es"). Compact and rows handle the same chip correctly by dropping it below the text. Fix: in the detailed card at accessibility sizes, stack the chip below the name and give the name and list title the full width. Apply the same rule to every chip on a Dashboard card (Near limit, Over budget, Archived, Shared with N).

**R8 (Medium, new): the Record purchase cost field clips at accessibility 5 with 7 digits.** "1000000" shows with the "$" overlapping and the first digit cut off. At accessibility sizes put the "Total cost" label above the field and give the field the full width.

**R9 (Low, new): the dimmed "Enter the total cost" button text is low contrast** (white on pale green in light mode, dark green on dark green in dark mode). It carries meaning, so raise the text contrast while keeping the dimmed look.
