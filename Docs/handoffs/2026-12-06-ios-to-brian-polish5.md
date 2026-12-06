# Handoff: iOS to Brian
Date: 2026-12-06
Package: POLISH5 (List detail and Dashboard polish: full pack review F1 to F8, Q4, R11). Branch `feat/polish5-list-detail-polish`, base `main` (POLISH2 merged, PR 61). Not pushed; Brian pushes and opens the PR (`gh pr create --base main`). P5-4 is not committed yet (the orchestrator commits it).
Contract version: backend commit c3f19fbf5d9877bf110dc7542695e551ac306cb8, decisions revision 51, spec sha256 da703187295207e6f05d9bc22a48413262e4f93a4d0931d82be287e8798fe0a1, CONFORMANT (read from `contract/VERSION` on disk).
Contract changed: no. Nothing under `contract/` or `LocalPackages/` was touched.
Contract issues found: none (`Docs/contract-issues.md` unchanged).
What the API team must do: nothing.

## What changed

| Story | Items | Result |
|---|---|---|
| P5-1 `550fd9c` | F1, F4 | Members row stacks at accessibility sizes (avatar, name and role on top, full-width "Remove NAME" text button below; names never break mid-word). Pure `MembersRowLayout`. Actions, Members and Edit list sheets use fit-content detents (`SheetFitDetents`, `appFitContentSheet`); Leave and Archive already fit |
| P5-2 `bd488ab` | F2, F3, F5, F6 | Group headers keep "· n" attached to the word (non-breaking), tile stacks above the label at accessibility sizes. Items-unavailable: banner "Couldn't load the items." with Retry, card has no "Pull down" text. Purchase banner and the list detail action banners say "Retry" (other screens keep "Try Again"). Compact pill sits on the meta line and wraps below only when it does not fit |
| P5-3 `ae57c38` | F7, Q4, R11 | Own-style tile lifted one step in dark (24% tint instead of 16%). Dashboard Rows: warn tag gives a gold tile with a dark icon, alert a cranberry tint with a cranberry icon (`TagTileColors`). Shared primary button grows with its label at accessibility sizes (14pt vertical padding, 44pt minimum) |
| P5-4 (uncommitted) | F8, pack, manifest, P5-1 follow-up | Toast scenario shoots the settled toast (one frame per mode). New pack tests: `groupHeaders` (bought and surprises at accessibility5) and `membersLarge`. Follow-up: Edit list sheet allowance 56 to 72 (`AppSize.sheetNavigationBar`) with a unit test. Report `Docs/reports/POLISH5-4-pack.md`; manifests copied to `Docs/reports/POLISH5-4-manifests/` (`main.json`, `toast.json`, `groups.json`, `editlist.json`) |

Reports: `Docs/reports/POLISH5-gate1.md`, `POLISH5-1-sheets.md`, `POLISH5-2-list-detail-states.md`, `POLISH5-3-tiles-and-button.md`, `POLISH5-4-pack.md`.

## Checks

- `scripts/verify.sh` after the follow-up: unit `6827 passed, 0 failed, 0 skipped`, ui smoke 57s, `=== verify: OK ===` (237s); raw summary in `Docs/reports/POLISH5-4-pack.md`.
- Edit list scenario re-run with `CT_SCREENSHOT_MATRIX=full`: pass, frames looked at (light and accessibility5).
- Limited Screenshots runs with `CT_SCREENSHOT_MATRIX=full` (11 test selections, plus a toast re-run and a groupHeaders re-run; all passed after one fix each). The whole Screenshots plan and the E2E lane were not run.
- No zip: the exports are /tmp folders (`/tmp/p54-main`, `/tmp/p54-toast`, `/tmp/p54-groups`, each with `manifest.json`); they will not last.

## Deviations and decisions for the design chat

1. **F7 lift applies to every own-style tile in dark** (list detail header, empty card and Dashboard own list), not only the gift tile in the empty card. Person-hue tiles are unchanged. The priority bars' empty segments are unchanged (`tintPair` untouched).
2. **R11 UI test asserts a 24pt glyph inset, not the brief's 12pt label inset.** SwiftUI exposes no label frame for a Button (it is one accessibility element), so the test measures pixel rows in the button's screenshot. At accessibility 5 without padding the glyphs sit about 13pt inside the label frame, so the brief's 12pt frame inset is asserted as 24pt of glyph inset. It was not run red against the old style (the first, 12pt version still passed with padding 0, which is why the threshold moved to 24pt).
3. **Edit list fit-height status: fixed in a P5-1 follow-up pass inside P5-4, still an estimate.** First seen on screen in P5-4: the 56pt nav bar allowance was about 13pt short (the form scrolled at normal size). `AppSize.sheetNavigationBar` is now 72 (unit test added, red then green). The re-run frame at normal size (light) shows the whole form with no scroll and no large blank; at accessibility 5 the sheet is the medium detent and scrolls. The 72 is a measured-by-eye estimate, not the real bar height; dark frames of the re-run not looked at. Actions and Members sheets fit. Separate, not touched: at accessibility 5 the Edit list name fields truncate ("Tommy's Wi…"), which belongs to the Forms spec.
4. **P5-1 unit tests were not run red first** (written in the same session as the implementation; they would not have compiled before the types existed). P5-2 and P5-3 unit tests were run red.
5. **Q4 scope:** only warn (Near limit) and alert (Over by) tags change the tile. Quiet, calm and neutral tags keep the person hue. At accessibility 5 the Dashboard Rows show no tile at all, so Q4 cannot be seen there.
6. **Group header at accessibility 5:** no mid-word break and no leading dot, but the stacked icon tile is large (about 110pt square) and makes the header heavy. The design chat may want it capped.
7. **Not seen on screen:** F7 (own-list tile) in dark at accessibility 5, Q4 alert (Over by), the enabled "Record purchase" button, most dark and accessibility5-dark frames of the scenarios run. The Dashboard pack has no accessibility5-dark mode.
8. **Q3 (person hue persistence) is still open** and out of scope for POLISH5.
9. Untracked or modified files left out of every commit: `Docs/design/ios-spec-01-dashboard.md`, `ios-spec-02-list-detail.md`, `review-polish1-2026-12-05.md` (the human's edits).
10. `Docs/process/ui-test-conventions.md` does not yet name the new pack scenarios (`toast` as a single frame, `groupHeaders`, `membersLarge`); it was outside the scoped list.

## Not done or partial

The items under deviations 7 and 10, and the estimate caveat of 3; no durable screenshot zip; the whole Screenshots plan was not run; the list detail UI classes were not re-run after the P5-2 fix pass (unit tests and smoke only).

One line for section 9 of PROGRAM.md: POLISH5 (iOS): Members row stacks at accessibility sizes, group headers and sheets fit, items-unavailable copy and Retry wording, Compact pill on the meta line, own-list dark tile lifted, Dashboard Rows tone tile, primary button grows with its label, toast pack frame fixed; branch `feat/polish5-list-detail-polish` ready for Brian to push, no contract change, Edit list sheet fit height corrected.
