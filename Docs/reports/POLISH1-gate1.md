# POLISH1 Gate 1 (Dashboard and List detail polish)

Date: 2026-12-04. Brief: `Docs/design/polish-list-2026-12-04.md` (no epic file; the list is the brief). Branch `feat/polish-dsh1-lst1`, one commit per story, never pushed.

## Contract slice

None. No API, model or capability-flag change. `contract/STATUS.md` is CONFORMANT; nothing is regenerated.

## Audit result (code vs list, from an Explore pass; re-verify before editing)

Already built, verify and pin with a test only: A1 (tab is "Lists"; only a stale comment at `Navigation/TabBarView.swift:16` says Dashboard), B8 (`AppRadius.groupTile` is 8), B10 (skeleton has no stat cells, guard test missing), B13 (per-member Remove exists; spec 02 section 9 and Gate 1 D10 say keep both). A2: the bar already uses the bought colour; the legend swatch (`DashboardLegendItem`) still uses the person hue.

## Stories

| Story | Items | Weight |
|---|---|---|
| POLISH1-1 | A3, A4 shared full-error state | solo |
| POLISH1-2 | A1 verify, A2 legend, A5 gift icon (Dashboard and List detail) | solo |
| POLISH1-3 | B1 archive copy, B12 rule 8 singular, B9 glyphs, B10 guard test, B8 and B13 pin tests | solo |
| POLISH1-4 | B4 56pt cap, B5 avatar top, B6 gallery equal height, B7 no leading dot, B11 chip border | solo |
| POLISH1-5 | B2 Record anyway variant, B3 cost parsing and inline error, LST-25 | full pipeline (purchase confirmation) |
| POLISH1-6 | Handoff and report | orchestrator |

## Acceptance criteria

- A3: full-error state scrolls, with a bottom inset for the tab bar; UI test asserts Retry hittable at accessibility 5 (extend `FullErrorReachabilityUITests`, no second test of the same thing).
- A4: card sits about 40% from the top of the content area; Retry 48pt tall, label plus 24pt each side. One shared component (`FullErrorStateView`), all 11 call sites unchanged in API.
- A5: a sentence with no tone uses `AppIcons.gift`; `AppIcons.calm` only for the calm tone. Dashboard (`DashboardSentence.iconName`) and `ListDetailToneMapping` both.
- A2: legend swatch uses the bought colour; person hue stays on avatar tile and budget bars.
- B1: Archive message is "NAME's list becomes read-only. Items stay, and purchases already recorded still count toward your spend and budget. This can't be undone." in both copies (`ListDestructiveCopy`, `DestructiveConfirmationSheet`); Leave copy unchanged except dropping "What is already on it stays." if present.
- B2: "Record anyway" keeps the cranberry fill as a named variant of the shared button style (not a one-file exemption); no `.destructive` role; hint "This puts you $X over budget for NAME."; scan tests that pin the one-file exemption updated to the named variant.
- B3: parser accepts locale grouping ("1,234.50"), max 999,999.99; inline error under the field after blur or when the disabled button is tapped: "Enter an amount like 24.99" (unreadable) / "Enter an amount under $1,000,000" (too large); button label stays "Enter the total cost" until valid; UI scenario LST-25. Money stays `Decimal`, two decimal places.
- B4: `CircleIconButton` and `ListItemBuyButton` scale with Dynamic Type, capped at 56pt (new `AppSize` token).
- B5: avatar tile top-aligned with the title block's first line (`ListDetailHeaderView`).
- B6: gallery cards in a row share the tallest card's height.
- B7: a wrapped meta line never starts with "·" (non-breaking space before the separator; spoken string unchanged).
- B9: List detail switch glyphs Detailed `rectangle.grid.1x2`, Compact `list.bullet`, Gallery `square.grid.2x2`. Dashboard switch untouched.
- B10: a test pins that the loading skeleton has no stat-cell row.
- B11: Neutral and Archived chips: secondary background, 1pt line border, text `text`.
- B12: one item reads "The only item on NAME's list is covered."
- B13: no behaviour change; a test pins Remove on regular member rows (for users who can edit) and on the co-owner row.

## Scope (files and folders)

`DesignSystem/` (Components, Icons, Spacing, Colors), `Features/Dashboard/`, `Features/Lists/`, `Features/Purchases/ViewState` and `Views`, `Navigation/TabBarView.swift` (comment), matching `ChristmasTrackerTests/` and `ChristmasTrackerUITests/`. Out of scope: contract, networking, repositories, auth, Wrapped pill tint (deferred), blind co-owner wording (B-3), "Purchases on this list" (B-2), spec 03.

## New interface

POLISH1-5 only: a named cranberry-confirm variant of the shared button style (view-layer style, no service or protocol). POLISH1-1: no signature change on `FullErrorStateView`. No new protocol anywhere. Everything else edits existing types.

## Gates

Gate 2: convention-reviewer on every story; acceptance-reviewer on POLISH1-5. `scripts/verify.sh` raw summary pasted in every report. UI plans are not required green (known red and intermittent per the LST1 handoff); run only the targeted UI test classes a story touches via `scripts/ui-test.sh`, and say plainly what ran.
