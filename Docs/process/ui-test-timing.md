# UI test timing and parallel workers

Measured with `scripts/ui-test.sh` (S2 timing report). Machine: M4 Pro, 48 GB. Date: 2026-12-02.
Simulator: iPhone 17, iOS 27.2. Wall time includes the xcodebuild build step (derived data was warm).

Commits: workers 1 and workers 3 (first run) ran on `db8d028`; every other run ran on `861ba7d`. The two
commits differ only in `scripts/verify.sh`, which UI runs do not touch. The default was changed to 3 afterwards
(`2658fd3`); the measured runs all passed `--workers` explicitly, except the Smoke in verify.sh.

## Dashboard plan, by worker count

| Workers | Wall | Passed / failed / skipped | Sum of test durations | Failing set |
|---|---|---|---|---|
| 1 | 990s | 59 / 0 / 1 | 977.4s | none |
| 3 | 413s | 58 / 1 / 1 | 951.4s | archivedLink (known) |
| 4 | 345s | 57 / 2 / 1 | 965.9s | archivedLink (known), `DashboardAccessibilityUITests/testDSH14_largeText_accessibility5DarkLayoutHoldsInEveryDensity()` |

Recommendation: 3 workers. Dashboard drops from 16.5 min to about 6.9 min, under the 8-minute target. Workers 4 is
only 17% faster than 3 and had one extra failure (a large-text layout test, not seen at 1 or 3 workers), so 4 is not
materially better. The default is 3.

The "known flake" is `DashboardDensityUITests/testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity()` ("the
view switch of compact is missing or did not become selected"). It is independent of workers: it failed alone at
1 worker (65s) and passed once in the serial plan run. It failed in every run after that (all 5 parallel plan runs
and the isolated run), so it is closer to a consistent failure than a rare flake. Open follow-up; not changed or retried.

### Slowest 10 and class totals (workers 1, 990s)

```
46.3s  DashboardStateUITests/testDSH12_viewSwitch_detailedToCompactToRowsPersistsAcrossRelaunchAndResetReturnsToDetailed()
45.6s  DashboardDensityUITests/testDSH12_persistence_compactSurvivesARelaunchAndSelectingDetailedAgainIsRemembered()
30.5s  DashboardAccessibilityUITests/testDSH14_largeText_accessibility5LightLayoutHoldsInEveryDensity()
30.5s  DashboardAccessibilityUITests/testDSH14_largeText_accessibility5DarkLayoutHoldsInEveryDensity()
26.5s  FullErrorReachabilityUITests/testRetryReachableAtAccessibility5_children()
23.6s  DashboardScrollKeptUITests/testDSH12_scrollPositionIsKeptWhenTheDensityChanges()
23.3s  DashboardDensityUITests/testDSH12_densities_limitTagsOfShoppingEntriesAreKeptInEveryDensity()
22.2s  DashboardDensityUITests/testDSH12_densities_everyEntryIsOneElementWithTheSameLabelValueAndTagAsDetailed()
21.4s  DashboardDensityUITests/testDSH12_densities_viewerAndCoOwnerKeepTheirTagWordsInEveryDensity()
20.4s  DashboardDensityUITests/testDSH12_switch_exactlyOneSelectedAtATime()
```

Class totals (s, tests): DashboardDensityUITests 223.2/10, DashboardHeaderUITests 166.9/13, DashboardSectionsUITests
141/11, DashboardAccessibilityUITests 90.5/4, ArchivedListsUITests 79.8/5, DashboardStateUITests 77.9/3,
DashboardStatCellLayoutUITests 50.8/4, E2EDashboardPersonaTests 42.1/3, FullErrorReachabilityUITests 41.5/2,
DashboardPillLayoutUITests 25.1/2, DashboardScrollKeptUITests 23.6/1, DashboardFullErrorUITests 15/1,
E2EDashboardEmptyUserTests 0.1/1. Overhead (wall minus sum): 12.6s.

### Slowest 10 (workers 3, 413s)

Overhead is negative with workers > 1 (sum of durations 951.4s exceeds the 413s wall): durations overlap. The same
tests dominate, with slightly longer individual durations (a clone shares the machine with two others).
Full per-run tables are in the result files under `build/ui-test-results/` (gitignored) and `/tmp/ct-meas-*.out`.

### Slowest 10 (workers 4, 345s)

DashboardDensity persistence 43.6s, DashboardState viewSwitch 42.9s, archivedLink 34.3s, DashboardAccessibility
largeText Light 31.1s, FullErrorReachability retry 25.5s, ScrollKept 22.6s, then three more DashboardDensity tests
(22.3s, 22.1s, 21.5s) and ArchivedLists sameRows 21.3s. Sum of durations 965.9s.

## Repeat check: Dashboard, 3 workers, `--repeat 2`

| Run | Wall | Passed / failed / skipped | Failing set |
|---|---|---|---|
| 1 | 404s | 58 / 1 / 1 | archivedLink |
| 2 | 389s | 58 / 1 / 1 | archivedLink |

Same signature in both runs (`fail/58/1/1`). The only failure is the known archivedLink test, so there is no
parallelism-introduced instability in these two runs.

## Full plan, 3 workers

430s wall. 62 passed, 1 failed, 2 skipped, 65 tests, sum of durations 1034.3s. Failing set: archivedLink (known).
Largest classes: DashboardDensityUITests 246.6s, DashboardHeaderUITests 171.4s, DashboardSectionsUITests 139.7s.
No serial Full run was taken (not needed for the recommendation; Dashboard serial is the comparison).

## Does parallel distribution go by test class?

Yes, as far as measured. `--only DashboardDensityUITests` (10 tests, one class, 216.8s of test time) at 3 workers
took 263s wall with 46.2s overhead. That is no faster than the serial class time, so one big class gains nothing.
Across the whole plan the speedup (2.4x at 3 workers, 2.9x at 4) is far below the worker count because
DashboardDensityUITests alone is about 223s and runs on one worker. Splitting that class is the largest remaining
speed lever. This was shown by the wall-vs-serial comparison, not by reading per-worker logs.

## Cloned simulators

After the parallel runs, `xcrun simctl list devices` shows no clones. Xcode keeps them in a separate device
set (`~/Library/Developer/XCTestDevices`), and `xcrun simctl --set testing list devices` showed none left. The sim
lock is a single directory lock held for the whole script, so a second run still exits 4 (unchanged code path,
covered by `scripts/test-sim-lock.sh`).

## testDSH11_loading_skeletonThenContent

Run alone with `scripts/ui-test.sh Full --only DashboardStateUITests/testDSH11_loading_skeletonThenContent` (serial):
it fails (52s, exit 65): "No matches found for ... dashboard.loading". The captured element tree shows a system
"Save Password?" sheet on screen. It passed in the parallel Full run (430s). So the failure is not parallel-only.
Not changed.

## Not measured

- Serial Full plan (not required to choose the count).
- Per-worker logs (the class-distribution finding is from the single-class timing instead).
- Workers 2, 5, 6 (outside the requested set).

## Sign-in time, form versus signed-in launch (UIT-SP-3, 2026-12-04)

Measured on one fresh simulator clone (`scripts/ui-test.sh Full --only <throwaway test> --workers 2`, a throwaway test that was
not committed). "Pass" order: signed-in, form, signed-in, form, so passes 1 and 2 are cold and 3 and 4 warm.

| Path | Cold | Warm |
|---|---|---|
| Real form: launch, type email and password, tap Sign In, dashboard shown AND the "Save Password?" sheet dismissed | 15.99 s | 11.05 s |
| `-uiTestSignedIn`: launch to dashboard shown (no form, no sheet) | 6.17 s | 5.38 s |
| Saved per sign-in | about 9.8 s | about 5.7 s |

Why the form is slower: both paths pay the launch (launch to the form being visible was 4.95 s cold and 5.24 s warm, about what the
signed-in launch takes to reach the dashboard); the form path then adds typing the two fields, the tap, the sheet arriving
4.6 s (cold) or 2.7 s (warm) after the tap, and the tap and wait to dismiss it (about 11 s cold and 6 s warm in total). The OLD helper also paid an
unconditional 3 s wait on every sign-in and, on a cold clone, still missed the sheet. Nearly every test in `Full` signs in
through `launchDashboard`, so each of those tests now saves about 5.7 s warm. Fresh-clone single-test runs after the fix:
`testLST10_emptyCanAdd_cardAndAddTheFirstItem` 14.7 to 20.6 s per run (it was 30 s or more and failing on the clone's first
run), `testBuyOpensRecordPurchaseForThatItem` 13.8 to 16.4 s, `ItemStatusIdentifierUITests` 13.0 to 15.2 s,
`testDSH12_scrollPositionIsKeptWhenTheDensityChanges` 19.1 to 23.4 s.

Whole `Full` plan after the fix (one run, 3 workers, `49f16ec`): 887 s wall, 140 tests, sum of test durations 2198 s. It is not
directly comparable to the 2026-12-02 figure (430 s, a smaller plan before the LST1 classes were added), so no whole-plan
speed-up is claimed here.

## Speed B (ui-test-speed-b, 2026-12-04)

Package ui-test-speed-b: split the big classes (S1), stop the body swipe loops on the last row (S2a), `-uiTestDashboardDensity` (S2b), light-only
screenshots by default (S2c), appearance and Dynamic Type investigation (S2d). Machine and simulator as above (M4 Pro, iPhone 17, iOS 27.2),
all runs 3 workers unless stated. Two measurement phases.

### Phase 1 (commit bea38e8, before the triage fixes)

| Run | Workers | Wall | Result |
|---|---|---|---|
| Screenshots, light only | 1 | 607 s | pass |
| Screenshots, light only | 3 | 290 s | pass |
| Screenshots, full matrix | 3 | 1206 s | 6 failures (Purchase pack at accessibility5, fixed in the triage) |
| Dashboard | 3 | 375 s | 2 failures: testDSH11 and testERR1 (both fixed in the triage by a signed-in launch) |

### Phase 2 (commit 0f33c0f, after the triage; working tree had only the unrelated Package.resolved and Docs/design changes)

| Run | Wall | Passed / failed / skipped | Target | Met |
|---|---|---|---|---|
| Dashboard, 3 workers | 325 s | 59 / 0 / 1 | <= 300 s (5 min) | NO, 25 s over |
| Screenshots, full matrix, 3 workers | 1247 s (20.8 min) | 47 / 0 / 0 | <= 25 min | yes |
| Screenshots, light only, repeat 2, run 1 | 289 s | 44 / 0 / 3 | <= 12 min | yes |
| Screenshots, light only, repeat 2, run 2 | 288 s | 44 / 0 / 3 | <= 12 min | yes |

The 3 skipped in light-only are the three non-light component gallery tests (`XCTSkipUnless` the full matrix); the one skipped in Dashboard is
the same skipped test as at 2026-12-02 (60 tests, 1 skipped). The two light-only runs have the same signature (`pass/44/0/3`, "differing_runs: none").

Dashboard comparison: 2026-12-02 figure 413 s with archivedLink failing (the plan then had 60 tests, 58 passed); bea38e8 375 s with DSH11 and ERR1
failing; now 325 s with nothing failing, including archivedLink (`testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity`). That is 21%
faster than 413 s and 13% faster than 375 s, but it misses the 5-minute target by 25 s. No tuning was done. The Dashboard baseline at af94ad6 was
not re-measured; the 2026-12-02 doc figure is used.

### Slowest 10 after (full matrix, 1247 s, sum of durations 3352 s)

```
114.2s  ListDetailBody2ScreenshotPackUITests/testScreenshotPack_stressGallery()
112.5s  ListDetailBody4ScreenshotPackUITests/testScreenshotPack_shopperGallery()
107.6s  ListDetailStatesScreenshotPackUITests/testScreenshotPack_staleBanner()
105s    ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_confirmInFlight()
104.5s  ListDetailSheetsScreenshotPackUITests/testScreenshotPack_membersCoOwner()
103.6s  ListDetailSheetsScreenshotPackUITests/testScreenshotPack_actionsCoOwner()
102.6s  ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_toast()
96s     ListDetailSheetsScreenshotPackUITests/testScreenshotPack_membersOwner()
94.2s   ListDetailBodyScreenshotPackUITests/testScreenshotPack_stress()
90.1s   ListDetailStatesScreenshotPackUITests/testScreenshotPack_loading()
```

Class totals, full matrix (s, tests): ListDetailSheetsScreenshotPackUITests 753.4/9, ListDetailPurchaseScreenshotPackUITests 609.4/7,
ListDetailStatesScreenshotPackUITests 334.8/4, ListDetailBody3 321.2/5, ListDetailBody2 305.7/4, ListDetailBody 295.6/4, ListDetailBody4 230.4/4,
ListDetailComponents 151/4, DashboardOver 75.9/1, FullError 75.7/2, DashboardNear 67/1, DashboardAllBought 66.3/1, Dashboard (dashFresh) 65.8/1.
The wall (1247 s) is set by Sheets (753 s) and Purchase (609 s) plus the third worker's share: one class stays on one worker.

Light only (289 s, sum 629 s): slowest tests are dashOver 31.4 s, dashNear 22.5 s, dashAllBought 22 s, dashFresh 22 s, Purchase confirmInFlight 21.3 s,
gallery light 21 s, Purchase toast 20.7 s, States staleBanner 19.3 s, Purchase budgetCheck 18 s, States loading 17.2 s. Class totals: Sheets 135.2/9,
Purchase 121.4/7, States 60.6/4, Body3 48.1/5, Body2 42/4, Body 41.3/4, Body4 36.3/4, DashboardOver 31.4/1, FullError 24.5/2, the other dashboard
packs about 22/1 each, Components 21.2/4.

Dashboard (325 s, sum 670 s): slowest 37.4 s `E2EDashboardPersonaTests/testDSH4_over_...` (mock launch), 28.7 s DashboardState viewSwitch, 27.7 s
DashboardDensity persistence, 24.5 s and 24.2 s DashboardAccessibility largeText Dark and Light, 20.5 s FullErrorReachability children, 17.7 s
ScrollKept, 17.6 s DensitySizes limitTags, 16.3 s DensityEntries everyEntry, 15 s FullErrorReachability dashboard. Class totals: DashboardAccessibility
65.4/4, E2EDashboardPersona 65.4/3, DensityEntries 58.8/4, Header 55.3/7, Density 53/3, ArchivedLists 51.6/5, State 50.9/3, Sections2 48.3/6,
HeaderPill 41.5/6, DensitySizes 41.4/3, Sections 35.8/5, FullErrorReachability 35.4/2, StatCellLayout 27.5/4, ScrollKept 17.7/1, PillLayout 13.4/2,
FullError 9/1. After S1 no Dashboard class is above 66 s (it was 223 s for DashboardDensityUITests).

### S2d finding (summary)

Nothing adopted. The app applies `-uiTestAppearance` and `-uiTestDynamicType` as in-app overrides (`preferredColorScheme`, `dynamicTypeSize`), and
those win over `simctl ui` appearance and content size changes, so a system-level mode switch would not change the capture. A relaunch costs about
5.4 s warm (signed-in launch, UIT-SP-3), so the saving would be at most about 5 s per extra mode, only for appearance (no XCUITest API changes
content size), only in the full matrix. Details in `Docs/reports/ui-test-speed-b-S2.md`.

### S2e: the sign-in wait

Gone from the paths measured here. Signed-in launches (`-uiTestSignedIn`) skip the form and the Save Password sheet; the triage moved the last
form-driven dashboard tests (DSH11, ERR1) to signed-in launches. The remaining sign-in time is the signed-in launch itself, about 5.4 s warm
(UIT-SP-3: launch to dashboard shown 6.17 s cold, 5.38 s warm). Tests that deliberately drive the real form (SignInSmoke, the E2E tests) still pay it.

### Attachment names

Full matrix: 692 distinct names. Light only: 115 and 119 distinct names in the two runs. Names are runtime-computed (shot numbers depend on
the scroll loop), so the comparison is at name level and group level. All 115 light names except one are in the full-matrix set; the
exception, `listDetailPurchase-errorBanner-light-02`, is a shot-count difference. The extra shots are in the compare-loop packs (Purchase, Sheets)
which S2a deliberately left unchanged: between runs of the same mode, `typedCost-light` had 5 or 7 shots, `overPurchaseNote-light` 5 or 7,
`errorBanner-light` 1 or 2, `actionsMember-light` 1 or 2, `actionsOwner-light` 1 or 2. So light is a subset by group and by shot 01, not strictly by
every numbered shot. Every pre-package group (scenario x mode, 37 dashboard names, 6 full-error, 68 body, 4 gallery plus toast, 36 sheets, 28 purchase,
16 states) at af94ad6 exists in the full-matrix set, with contiguous numbering from 01. No pre-package bundle with the whole packs existed
(the older `/tmp/ct-ui-results-Screenshots-*` bundles are single-test or single-class runs).

### Not measured

- Dashboard at af94ad6 (not re-measured; the 2026-12-02 doc figure is used).
- Screenshots at af94ad6 (no pre-package whole-plan figure; the S1 to S2 effect on the Screenshots plan is judged from phase 1 vs the 1 worker run).
- Full plan after the package (not requested), serial full-matrix Screenshots, any worker count other than 1 and 3.
- Pixel comparison of any pre- and post-package image (none existed in a bundle).

### Open follow-ups

- Dashboard is 325 s against a 300 s target. The slowest classes are now flat (65 s at most), so the next gain is the launches in the E2E persona test
  (37 s) and the DSH-12 relaunch tests (about 28 s each).
- `DashboardStateUITests/testDSH10_stale_failedRefreshShowsBannerKeepsDataAndRetryClearsIt` and
  `FullErrorReachabilityUITests/testRetryReachableAtAccessibility5_dashboard` failed in 2 of 3 runs of a 3-worker repeat of three classes at
  the triage (see `ui-test-speed-b-triage.md`). They passed in the whole Dashboard plan on 0f33c0f. Not diagnosed; a candidate parallel flake.
- `testERR1` (full-error dashboard retry) failed only under 3-worker load at af94ad6 and bea38e8 and passes with a signed-in launch; the step-level cause
  is unproven.
- The accessibility5 Record purchase sheet: the cost field starts under the pinned bottom bar and a user must scroll first (triage A). With the
  test scroll the typed shot (`listDetailPurchase-typedCost-accessibility5-05`) shows the cost field (value 20, label "Total cost" clipped at its
  lower edge), the Record purchase button and Cancel, with the keyboard up. A human decision on the layout is open.
- Purchase and Sheets pack shot counts vary between runs (compare loop, see above); a stable stop rule like S2a's would also fix this and shorten them.
- `ListDetail*` regression class candidates for splitting once timed: the Screenshots packs Sheets (753 s full, 135 s light, 9 tests) and Purchase
  (609 s full, 7 tests) set the wall of the full matrix; ListDetailStates (335 s) is next. The regression (non-pack) classes ListDetailStatesUITests,
  ListDetailSheetsUITests, ListDetailPurchaseUITests have no per-class timing yet.
