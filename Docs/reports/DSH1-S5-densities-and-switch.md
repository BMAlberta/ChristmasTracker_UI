# DSH1-S5: Compact and Rows densities, view switch, archived rows, large-text layout

Branch feat/dsh1-dashboard. One commit on top of 8c64924 (red tests squashed with the implementation).

## What changed

- `DashboardScreenModel`: `viewMode` (private(set)), `setViewMode(_:)` (writes through the store; no fetch, no content change), trailing init parameter `viewModeStore: any DashboardViewModeStoring` (required, no default; the harness passes an in-memory store). The mode is read in init. `DashboardView` passes the store from the environment (`\.viewModeStore`).
- New `DashboardViewSwitch`: icon-only segmented control, three buttons (labels "Detailed cards", "Compact cards", "Rows"), `dashboard.viewSwitch*` ids, 44pt minimum targets, selected trait. It sits in the SHOPPING FOR section header only (ruling). At accessibility sizes the header stacks (label, then switch).
- New `DashboardDenseEntryView` (Compact card and Rows): one a11y element per entry (clear button, same label/value/hint as Detailed), drawn texts/avatar/bar hidden, the tag is a real in-layout view with its own `dashboard.tag.<id>` element (sibling, not in the label). Meta line (`DashboardEntryMeta`): "n of m bought · $S of $L" for counts, quiet words otherwise (own/following never carry counts). Compact: small avatar, name, meta, tag or chevron, bar, edge. Rows: no card, no bar, tag icon replaces the initial. At accessibility sizes avatar and chevron are dropped and the tag sits under the words.
- `DashboardCardView` gained `density` (default `.detailed`); Detailed is untouched.
- New `DashboardGroupedRows`: one card per section, 1pt dividers; used by the Rows density and by `ArchivedListsView` (restyled to grouped Rows with small avatar, name, title, chevron; keeps the S4 contract: label "NAME. TITLE.", no value, no tag).
- Scroll position kept: one view tree, only the entry views change (DSH-12 test passes).
- SPENT wrapping: `StatCell` value uses `fixedSize(horizontal: true)` (never wraps, never abbreviated); `DashboardHeaderView` picks `ViewThatFits`: three in a row, else two plus one, else one column; always one column at accessibility sizes.
  A first attempt used `lineLimit(1)` + `minimumScaleFactor`; the existing `TypographySourceScanTests` (`noMinimumScaleFactor`, `lineLimitUsage`) forbid both in Features/DesignSystem, so I did not weaken them and used the layout approach instead.
- DesignSystem additions: `AppSize.avatarSmall` (32), `AvatarTile(iconName:)`, `appCard(padding:)` with `AppCardStyle.groupedPadding`. (The switch and grouped card use `appCard` because `SurfaceSourceScanTests` forbids hand-built cards.)
- Currency: `DashboardDefaults.currencyCode = "USD"`, the single constant used by the view, the model call site and previews. Known limitation: no currency setting exists yet; amounts are always USD (StatsView does the same).
- Plans: `Full.xctestplan` now skips only `DashboardScreenshotPackUITests`; all other Dashboard classes (and the DSH-12 test) run in Full. `Dashboard.xctestplan` already listed them. `Docs/process/ui-test-conventions.md`: `dashboard.viewSwitch*`, `dashboard.row.<id>`, tag in any density, `archived.*`, Dashboard and Screenshots plans, export command.

## Verification (raw), final run after the Gate 2 fix round

```
scripts/build.sh               -> ** BUILD SUCCEEDED **
scripts/test.sh                -> --- xcodebuild exit status: 0 ---
                                  --- tests: 5955 passed, 0 failed, 0 skipped ---
scripts/ui-test.sh Smoke       -> run 1: pass, 1 passed, 0 failed, 0 skipped, 26s, exit 0
scripts/ui-test.sh Dashboard   -> run 1: pass, 55 passed, 0 failed, 1 skipped, 825s, exit 0
scripts/ui-test.sh Full        -> run 1: pass, 59 passed, 0 failed, 2 skipped, 887s, exit 0
scripts/ui-test.sh Screenshots -> run 1: pass, 4 passed, 0 failed, 0 skipped, 720s, exit 0
```
An earlier Screenshots run failed: `testScreenshotPack_dashOver`, "the archived link is missing" (the new lower-half capture waited for an archived link that `dashOver` does not have); the capture now just scrolls. Earlier in the story, before the fix round, a unit run failed 3 scan tests (`SurfaceSourceScanTests`, `TypographySourceScanTests` x2), fixed in code, tests untouched.

Skipped, did not run: `E2EDashboardEmptyUserTests/testDSH9_empty_...` (Dashboard and Full) and `E2EWriteListTests/testNewUserCreatesListAndSeesItOnDashboard` (Full): no E2E registration code or instance. The E2E plan was not run.

Flake check, `scripts/ui-test.sh Dashboard --repeat 5`:
```
run 1: pass, 55 passed, 0 failed, 1 skipped, 821s, exit 0
run 2: pass, 55 passed, 0 failed, 1 skipped, 819s, exit 0
run 3: pass, 55 passed, 0 failed, 1 skipped, 820s, exit 0
run 4: pass, 55 passed, 0 failed, 1 skipped, 822s, exit 0
run 5: pass, 55 passed, 0 failed, 1 skipped, 822s, exit 0
--- ui test plan Dashboard: 5 run(s), 4107s wall ---
--- overall: pass ---
```
No flakes; nothing passed on retry.

`scripts/verify.sh`, raw start of the output (the TrackerAPI package and script-test steps print several hundred lines of passing test lines, omitted here) and raw ending:
```
=== verify: derived spec ===
Transformed 5 null-schema properties.
Derived spec is up to date.
=== verify: build ===
destination: platform=iOS Simulator,id=75A7BAE2-47DA-428F-BE13-B49B9135A6B9 (iPhone 17, iOS 27.2)
--- errors (first 20) ---
--- last 8 lines of /tmp/ct-build.log ---
PruneExplicitPrecompiledModules /tmp/ct-derived/Build/Intermediates.noindex/ExplicitPrecompiledModules

PruneExplicitPrecompiledModules /tmp/ct-derived/Build/Intermediates.noindex/SwiftExplicitPrecompiledModules

note: Removed stale file '/tmp/ct-derived/Build/Products/Debug-iphonesimulator/ChristmasTracker.app/PlugIns'

** BUILD SUCCEEDED **

=== verify: configuration check ===
check-config: all configuration values OK
=== verify: unit tests ===
destination: platform=iOS Simulator,id=75A7BAE2-47DA-428F-BE13-B49B9135A6B9 (iPhone 17, iOS 27.2)
--- simulator 75A7BAE2-47DA-428F-BE13-B49B9135A6B9 ready in 0s ---
--- xcodebuild exit status: 0 ---
--- tests: 5955 passed, 0 failed, 0 skipped ---
--- test run: 87s of test execution ---
--- result bundle: /tmp/ct-results-1796085731.xcresult ---
=== verify: ui smoke ===
destination: platform=iOS Simulator,id=75A7BAE2-47DA-428F-BE13-B49B9135A6B9 (iPhone 17, iOS 27.2)
run 1: pass, 1 passed, 0 failed, 0 skipped, 25s, exit 0, bundle /tmp/ct-ui-results-Smoke-1796085825-1.xcresult
--- ui test plan Smoke: 1 run(s), 25s wall ---
--- overall: pass ---
--- result file: build/ui-test-results/05dea7147e-Smoke-20261130-194345.txt ---
...
=== verify: step timings ===
   0s  derived spec
  11s  build
  14s  configuration check
  94s  unit tests
  25s  ui smoke
   5s  TrackerAPI package tests
   1s  import audit
  12s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
 170s  total
=== verify: OK ===
```

Per-test: every test of DashboardDensityUITests, DashboardScrollKeptUITests, ArchivedListsUITests, DashboardStatCellLayoutUITests, DashboardAccessibilityUITests, DashboardPillLayoutUITests (new) and the DSH-12 test in DashboardStateUITests passed; the 8 unit tests of DashboardScreenModelViewModeTests passed.

## Existing tests edited

No pre-existing green test was weakened. Test-side files that this story's commit touches (all authored in the S5 red-tests step, reasons in `DSH1-S5-red-tests.md`):
- `DashboardAccessibilityUITests` (rewritten: audit types fixed, two explicit layout tests added).
- `DashboardStateUITests` DSH-12 test (strengthened: smaller card in Compact, smaller row in Rows, wait after relaunch, Detailed again proven by card height).
- `Pages/DashboardHomeScreen.swift` (Density, `viewSwitch`, `select`, helpers) and `UITestIdentifiers.swift` (`Archived`).
- `Full.xctestplan` (the skips for the red classes and the DSH-12 test removed in this commit; only the screenshot pack stays skipped) and `Dashboard.xctestplan` (new classes, and `DashboardPillLayoutUITests` in this fix round).
- Fix round: `DashboardScreenModelHarness.swift` now passes an in-memory `RecordingViewModeStore()` (the init parameter became required); `DashboardScreenshotPackUITests` extended.

## Fix round after Gate 2 (done by the implementer solo)

The pill fix and its test were done by the implementer alone, with no separate test-writer: the change is small, in the same commit, and the test was written first and shown red before the fix.

1. Countdown pill at accessibility5 (S4-origin defect, found by the acceptance reviewer in the screenshots, fixed here): the pill sat beside the plus button, broke inside a word ("40 days / to / Christm / as"), measured 209pt tall and pushed the plus button and greeting down. `DashboardHeaderView.topRow` now, at accessibility sizes, puts the plus button in the trailing top corner and the pill on its own full-width row below it; the pill wraps only at spaces. No lineLimit or minimumScaleFactor (the scan is untouched), copy unchanged.
   - New `DashboardPillLayoutUITests` (in the Dashboard plan, so also in Full), two tests, `dashNear` and `dashOver` at accessibility5: pill inside the screen width, plus button hittable and in the top third without scrolling, plus button at the trailing edge, pill no taller than 130pt. The bound comes from measurement: 209pt before, about 105pt after (two lines at spaces; the phrase is wider than the screen at this size so one line is not possible without shortening the copy). Red before the fix (`the pill is 209.33pt tall`), a first fix attempt at 104.7pt made me recalibrate the bound from a 90 guess to 130, green after.
   - Can prove: no overflow, the plus button not pushed down, the pill not grown by a mid-word break. Cannot prove: the exact break points, or that no word is split in a pill under the bound (its text is not queryable); the screenshot covers that.
   - Seen in `dashOver-accessibility5-detailed`: plus button top right, pill below it on two lines "40 days to / Christmas" with the snowflake, then the greeting; no mid-word break.
2. Screenshot pack extended: the full matrix, per fixture Detailed, Compact and Rows in light, dark and accessibility5 (36 launches), plus `dashOver-light-detailed-lower` (scrolled lower half, default size). `dashOver` has no archived list, so that capture shows own and following only (the archived link is covered by the `dashStress` density tests). Exported to `/private/tmp/claude-501/-Users-brian-Development-christmasTracker-mobile-ui/c49328b4-16fe-452e-b799-4b6008733f14/scratchpad/shots3` (not committed). Viewed: a5 Detailed (pill fix), a5 Compact and a5 Rows (both scrolled to the view switch: the switch stacks under the section label "SHOPPING FOR", which wraps over two lines at spaces, the selected segment is highlighted, the first entry has name and wrapped meta line with no avatar; Compact shows the warn edge, Rows a plain grouped card). Not viewed one by one: the other fixtures and dark variants.
3. N1: the `viewModeStore` init parameter of `DashboardScreenModel` is required (no default); `DashboardScreenModelHarness` passes `RecordingViewModeStore()`.

## Deviations and design questions

- Header cells at default size now use ViewThatFits: with very large amounts the cells go two plus one instead of three in a row.
- Rows edge (warn/alert border) is not drawn; the tag carries it. Compact keeps the edge.
- The meta line has no "k by you" (open data ask from S4).
- At accessibility sizes Compact/Rows drop avatar and chevron.
- Design question: users with no SHOPPING FOR section have no switch (ruling).

## Not done or partial

- Empty archived state not built (ruling).
- Sign-out does not clear the view mode (ruling).
- Dark and accessibility5 screenshots were exported but not individually inspected.
- Currency is still hardcoded USD (single constant).
- E2E lane not run.
