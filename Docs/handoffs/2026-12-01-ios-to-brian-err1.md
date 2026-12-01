# iOS handoff to Brian, 2026-12-01 (ERR1 package: one full-error state)

Source: Docs/design/ios-design-language.md 5.12 (full-error state), Docs/design/ios-spec-01-dashboard.md v2.2 section 12. Branch `feat/err1-full-error-state`, from main after the DSH1b merge. One commit per story. Nothing is pushed. Gate 1 is Docs/reports/ERR1-gate1.md.

## Contract issues found

None. No networking or API model work.

## What changed

| Story | Commit | Result |
|---|---|---|
| E1 | ad55e83 | `FullErrorState` (pure: "Couldn't load <what>", the policy sentence, "Nothing was lost", "Retry") and `FullErrorStateView` in DesignSystem. Cranberry-tint tile with `exclamationmark.circle`, words in text colors, one primary Retry (44pt), tile text is one VoiceOver element then the button, announced on appear. Previews light, dark, large type. |
| E2 | 67696ee | All eight screens render it for the policy `.fullError` outcome: Dashboard "your lists", List detail "this list", Create list child load "your children", Item detail "this item" (including not-loaded), Children "your children", Stats "your stats", Purchase history "your purchases", Budget editor picker "your budgets". Stale, merged and two-banner outcomes still use `InlineErrorBanner`. `UX1aErrorScanTests`: rule 4 keeps the old error views banned and allows `FullErrorStateView`; new rule 7 (no own error tile or "Couldn't load" literal in the scoped folders); `ErrorStateView.swift` deleted. New scan `FullErrorScreensScanTests`, new fixture `dashFullError`, new UI test `DashboardFullErrorUITests`. |
| E3 | f496f02 | Screenshot pack gains 6 images (`fullError-<dashboard|children>-<light|dark|accessibility5>`, 37 to 43), fixture `childrenFullError`, `FullErrorReachabilityUITests` (Retry reachable by scrolling and recovers, at accessibility5, Dashboard and Children). |

Final figures on f496f02: 6,031 unit tests pass; Dashboard plan 59 passed, 0 failed, 1 skipped (E2E registration test); Screenshots 6 passed; Full plan 61 passed, 0 failed, 2 skipped (measured on E2, before E3 added tests); `scripts/verify.sh` OK. The E2E plan was not run.

Gate 2: convention-reviewer passed E1, E2, E3 and the late E3 reachability additions. acceptance-reviewer passed E1 and E2 (code and tests), and E3 for light and dark on both screens, conditional on accessibility5 (below).

## Decisions for the design chat

1. Vertical position. 5.12 says "centered in the content area". On both Dashboard and Children the card sits in the upper third with a large gap above the tab bar; horizontally it is centered. The component asks for full height but a ScrollView or List row does not give it. Top-weighted, or truly centered?
2. Accessibility5. The title wraps to three lines. On Children the body and "Nothing was lost" run off the bottom and Retry is not visible at rest; on the Dashboard the lower half of Retry sits under the floating tab bar. The UI tests show Retry becomes tappable after scrolling and that tapping recovers, but tappable is not the same as fully clear of the bar and no scrolled-state image exists. Acceptable, or add a bottom margin or a compact variant?
3. Dark tint. The tile is a faint dark-brown tint with a pink-red icon. Reads as the red family; confirm it is strong enough.
4. Create list: the children-load failure lost its Dismiss action (a full error has one button, Retry, and is not dismissible). The form, Cancel and Create still work while it shows. Confirm.
5. Item detail not-loaded now reads "Couldn't load this item. This item could not be loaded. Nothing was lost". Correct but repetitive; the copy of the second sentence needs a pass.
6. Budget editor shows "Couldn't load your budgets" for a failed people-picker load. As specified in Gate 1; "your people" may read better.
7. Cranberry: the tile uses `destructiveColor`. It reads cranberry in the images; the asset behind it was not opened.

## Anything the API team must do

Nothing. The per-list bought-by-you counts ask from the DSH1 handoff is unchanged.

## Open items

- Test follow-up: `FullErrorReachabilityUITests` and the pack query the Children screen directly (`profile.childrenRow`, "Retry" by title, `cells.firstMatch` for recovery). Declare the identifiers in `UITestIdentifiers.swift`, add a Children page helper, and tighten the weak recovery assertion. The pack already did this; inherited.
- A visual overlap check for Retry versus the tab bar after scrolling (frame check or a scrolled screenshot) would settle design item 2.
- Only the Dashboard and Children are in the screenshot pack. List detail, Item detail, Stats, Purchase history, Create list and Budget editor use the same component but are not imaged. Stats needs a failure seam in its mock repository to be imaged; Create list and Budget editor sit in a card and a form, the layouts most likely to look off.
- No UI test taps Retry on Children outside the reachability test; Stats two-banner outcome with nothing cached has no new unit test.
- Source scans are text-window heuristics, so they can miss or false-flag.
- Process: the implementer's Dashboard plan figures went from 56/1 (DSH1b) to 57/1 (E2) to 59/1 (E3): one test per addition. The acceptance reviewer viewed the export in `/tmp/ct-shots-20261201-1130` by manifest name; export folders must still be new and empty.
- Carried over from DSH1b: header-constant polish comments, parameterised meta-line vs VoiceOver test.
- Next: List detail (spec 02).

## PROGRAM.md section 9 (one line)

ERR1 done 2026-12-01 (unpushed, `feat/err1-full-error-state`, 3 story commits plus handoff): one `FullErrorStateView` in DesignSystem used by all eight screens for the full-error outcome, `ErrorStateView` deleted, scan rule 4 changed once and rule 7 added, screenshot pack 43 images; Gate 2 passed, verify OK; design-chat questions on vertical position and accessibility5 Retry in the iOS handoff; List detail (spec 02) next.
