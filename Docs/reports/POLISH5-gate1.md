# POLISH5 Gate 1: List detail and Dashboard polish (full pack review F1 to F8, Q4, R11)

Branch `feat/polish5-list-detail-polish`, base `main` (POLISH2 merged, PR 61). Path: solo per story (view polish, no auth, flag logic, purchase confirmation or repository change). Convention-reviewer at Gate 2 on every story. One commit per story.

Source: `Docs/design/ios-spec-02-list-detail.md` section 17 items 13 to 15, `Docs/design/ios-spec-01-dashboard.md` sections 2 and 5.3, `Docs/design/review-polish1-2026-12-05.md` "Full pack review". The three spec and review docs carry uncommitted human edits; do not stage or modify them.

## Contract slice

None. No API, capability-flag or contract change. Nothing under `contract/` or `LocalPackages/`. Visibility logic is untouched: blind viewers keep seeing no counts, pills or hints.

## Stories

| Story | Items | Area |
|---|---|---|
| P5-1 | F1, F4 | Members sheet stacked row at accessibility sizes; Actions, Members, Leave and Edit list sheets use fit-content detents |
| P5-2 | F2, F3, F5, F6 | Group header wrapping; items-unavailable banner and card copy; purchase error banner "Retry"; Compact pill on the meta line |
| P5-3 | F7, Q4, R11 | Own-list gift tile dark lift; Dashboard Rows tone tile; shared primary button padding at accessibility sizes |
| P5-4 | F8, tests, report, handoff | Screenshot pack scenarios, manifest, handoff |

## Acceptance criteria

1. F1: at accessibility sizes the Members row stacks. Avatar and name (and role) on top at full width; Remove is a full-width text button "Remove NAME" below (co-owner row: "Remove NAME as co-owner"). Names and roles never break mid-word. Normal sizes unchanged. Identifiers unchanged (`members.row.<personId>`, `members.remove`).
2. F2: group header labels never break inside a word. "· n" stays attached to the word before it, or the count drops to its own line. No line starts with "·".
3. F3: with no cached item data, the banner reads "Couldn't load the items." with Retry, and the card has no "Pull down to try again" text anywhere. The stale banner (cached data shown) keeps Retry and Dismiss.
4. F4: Actions, Members, Leave and Edit list sheets use a detent that fits their content (same mechanism as the Archive sheet); at accessibility sizes content scrolls.
5. F5: the purchase error banner action reads "Retry". No "Try Again" remains in the list detail or purchase banner path.
6. F6: Compact: the state pill sits on the meta line; wraps below only when it does not fit.
7. F7: own-list gift avatar tile fill lifted one step in dark mode (emptyRecipient, recipient) so it reads at accessibility 5.
8. Q4: Dashboard Rows: when a tag replaces the initial, the tile uses the tag's tone. Warn (Near limit): gold fill, dark icon. Alert (Over by): cranberry tint, cranberry icon. Gold is never an icon colour on a light surface. Person hue is unchanged where no tag replaces the initial.
9. R11: shared primary button at accessibility sizes grows with its label: at least 14pt padding above and below the text, the normal minimum height, label centred line by line. Applies to every screen through the shared style.
10. F8: toast captured at its settled state; accessibility 5 frames for the Members sheet and a group header; only the affected scenarios run with `CT_SCREENSHOT_MATRIX=full`; manifest included.

## Test requirements (from the brief)

- At accessibility 5 the Members row's name element is at least 60% of the row width (UI test).
- The F3 state shows no "Pull down" text (unit and UI).
- At accessibility 5 the primary button label's frame is inset from the button's frame by at least 12pt top and bottom (UI test).
- Unit tests for each pure decision (stack-or-inline, header composition, detent choice, tile tone mapping, padding rule) where one is introduced.

## New interface

Pure decision types only, if the implementer needs them, each small, `Equatable, Sendable`, tested directly. No new protocol or service. Scan tests apply: files under 400 lines, bodies under 40 lines, DesignSystem tokens only (AppColors, AppTypography, AppSpacing, AppIcons), no raw colors, spacing or type, no Combine, no GCD, no force unwrap.

## Scoped folders

`Features/Lists/` (Views, Components, ViewState), `Features/Purchases/ViewState/RecordPurchaseErrorPresentation.swift` and `Features/Shared/ErrorPolicy/` (copy only), `Features/Dashboard/` (Rows tile), `DesignSystem/` (AppButtonStyles, button spec, avatar tile tokens), `App/UITestSupport/` (fixtures and screenshot scenarios), `ChristmasTrackerTests/`, `ChristmasTrackerUITests/`. Anything outside this list: stop and report.

## Out of scope

"Purchases on this list" (B-2), Edit list restyle (Forms spec), person hue persistence.
