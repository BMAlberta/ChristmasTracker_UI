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
