# iOS handoff to Brian, 2026-11-30 (DSH1 package: redesigned Dashboard, Lists tab)

Source: Docs/design/ios-spec-01-dashboard.md (v2) and Docs/design/ios-design-language.md (v2.1). Everything is on `feat/dsh1-dashboard`, branched from main, one commit per story. Nothing is pushed. Naming: S3, S4 and S5 are stories; `DSH-n` always means a spec scenario (DSH-1 to DSH-21).

## Contract issues found

None. contract/STATUS.md says CONFORMANT. No networking or API model work. One data finding from the audit (Docs/reports/DSH1-0-data-feasibility.md): public lists are not returned in a non-member's `GET /lists` (local-development.md section 8), so the dashboard only ever shows lists the person belongs to or follows. No row was added to Docs/contract-issues.md.

## What changed

| Story | Commit | Result |
|---|---|---|
| DSH-0 | ad6b714 | Data feasibility audit: what the existing endpoints can feed the dashboard, and what they cannot. |
| DSH-1a, DSH-1c | 71e3f98, 2393b5b | Design docs added to the repo (spec 01, design language v2.1, spec 02 list detail for the next package). |
| DSH-1 | 9771e07 | Nunito variable fonts registered at runtime (no Info.plist or project edits), type roles, metric and person-hue colors (8 hues), icons, radii, StatCell, Tag, AvatarTile. |
| DSH-2 | fa6df2e | Dashboard logic with unit tests: injectable clock, countdown pill state, sentence, sections, stat cells, hue assignment (persisted on the device, cleared at sign out), view-mode store, list relation. |
| S3 | c585468 | 14 mock fixtures, launch options and the dashboard UI tests, red until S4 and S5. Dashboard test plan. |
| S4 | 8c64924 | New `DashboardScreenModel` and screen: header, skeleton loading (static under Reduce Motion), stale banner, empty and error states, Detailed cards (one accessibility element per card, tag as a sibling element), minimal archived screen. Old search, filter, swipe-to-archive, segment picker and `ListPreviewCard` removed (archiving stays in List detail). |
| S5 | 15ab891 | Compact and Rows densities, view switch in the SHOPPING FOR header (remembered on the device, scroll kept), grouped archived rows, SPENT value on one line, large-text layout (pill on its own row at accessibility sizes), Screenshots plan (37 images, not part of Full). |

Final figures on 15ab891: `scripts/verify.sh` OK in 169s; 5,955 unit tests pass; Smoke 1 of 1; Dashboard plan 55 passed, 0 failed, 1 skipped, five consecutive runs identical (no flakes); Full 59 passed, 0 failed, 2 skipped. The skips are DSH-9 (empty new user) and the E2E write test, which need the E2E instance and registration code; the E2E plan was not run in this package. `E2EDashboardPersonaTests` (3 tests) are in the Dashboard plan and passed in every run; see the S4 report for how they are set up.

Gate 2: convention-reviewer on every story and acceptance-reviewer on S4 and S5, all passed. The S5 acceptance review's screenshot check found one real defect (the countdown pill broke mid-word at accessibility5); fixed in the same commit with a test that was red first. Both stories had a fix round amended into the single commit and re-reviewed.

## Decisions for Brian and the design chat

1. First-load error: the spec asks for a standard error card with retry; the code uses `InlineErrorBanner` because `UX1aErrorScanTests` forbids `ErrorStateView` under Features/Dashboard. Relax the scan for the Dashboard, or accept the banner?
2. Header: a light brand-green tint, not the spec's gradient with snowflake motif, because Features code has no on-primary text color token. Add the token, or accept the tint?
3. Legend: "Bought n / Open n" in place of the spec's "You / Others / Open" and "BY YOU", and no "k by you" in the meta line. Needs the per-list bought-by-you counts (API ask below).
4. Users with no SHOPPING FOR section (only own, viewer or all-bought lists) have no density switch, because the spec puts it in that header only.
5. Rows draws no warn or alert edge and the tag icon replaces the person's initial, so two rows in the same state differ only by name. Intended?
6. At accessibility sizes: the pill rule (now full-width row below the plus button, wrapping at spaces), the sentence taking about six lines so the stat cells fall below the fold (compact header?), and Compact and Rows dropping avatar and chevron.
7. The "$X of $Y" pair splits across lines in the meta line at default width.
8. Spec text: DSH-1 says "three cards" but the data has two buyable; DSH-7 says "four sections" but there are three. Copy for viewer-only, archived-only and the Christmas rules is interim.
9. Colors: warn tag and cell use a gold tint, not solid gold; Indigo in dark measures 4.57:1 against the doc's 4.7; own-list initial in dark measures 3.73:1; Tag radius 8 against 10; tag copy "Over by $X" against "$X over".
10. Identifiers use `dashboard.*`, not the spec's `dash.*`.
11. View mode survives sign-out by design (spec: "Remembered on the device"); only `-uiTestResetState` clears it. Hues are cleared at sign out.
12. Mock list "Viewer Sample List" was renamed "Guest Sample List" so a card label does not contain the tag word "Viewer" (the privacy tests check that). Revert if you would rather change the tests.
13. CLAUDE.md still says one branch per story (UT handoff decision 4, unchanged).

## Anything the API team must do

One ask, not blocking: per-list counts of items bought by the requesting user (and by others), so the Detailed legend can show "You / Others / Open" and the meta line "k by you". Spec section 9, item 1. Until then the dashboard shows total bought and open only. Nothing else.

## Open items and next packages

- Next screen: List detail, Docs/design/ios-spec-02-list-detail.md (not read yet).
- Not built: SHOPPING FOR sorting and filtering (agreed to add later), the birthday countdown variant, the four-cell variant, the empty archived state (no flow reaches it, no copy), hue persistence across devices.
- Currency is hardcoded: `DashboardDefaults.currencyCode = "USD"`, one constant. Take it from the account when a currency setting exists.
- Scroll-kept test tolerance is 2pt after a 120pt scroll; Rows might clamp on short lists.
- Screenshots: the pack runs only with `scripts/ui-test.sh Screenshots` (export command in Docs/process/ui-test-conventions.md). Dark and accessibility5 variants were exported for all fixtures but only some were viewed. A design-conformance review from the screenshots is still to do.
- Pill test bound of 130pt was calibrated after the fix (first fix measured about 105pt; the broken layout 209pt). It cannot prove break points; the screenshots cover that.
- UT3 snapshots (spike swift-snapshot-testing on Xcode 27, or ImageRenderer) would give a cheaper visual regression than the screenshot pack.
- Flaky auto-attempt tests still block parallel testing (UT handoff).
- Environment-key defaults write to `UserDefaults.standard` in previews (W2). `makeProductionClearables` takes an optional hue assigner, guarded by `ProductionClearablesWiringScanTests`.
- Harness comment in `DashboardScreenModelHarness.swift` line 17 still lists the old init signature (cosmetic).
- Debris: `ChristmasTracker/ChristmasTracker.xcodeproj/-Xcc/` (and an empty `-I`) is untracked, left by a mistaken xcodebuild call; never committed. Remove with `rm -r "ChristmasTracker/ChristmasTracker.xcodeproj/-Xcc" "ChristmasTracker/ChristmasTracker.xcodeproj/-I"`.
- Subagents occasionally broke command habits (`&&`, `sed`, `;`); disclosed in reports, informational only.

## PROGRAM.md section 9 (one line)

DSH1 done 2026-11-30 (unpushed, `feat/dsh1-dashboard`, 8 commits): redesigned Dashboard (header, pill, stat cells, states, Detailed/Compact/Rows with a remembered switch, grouped archived rows, Nunito and design tokens, 8 person hues, fixtures, Dashboard and Screenshots plans), all Gate 2 passed, verify OK; one API ask (per-list bought-by-you counts) and design questions listed in the iOS handoff; List detail (spec 02) next.
