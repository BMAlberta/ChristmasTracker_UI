# UIT-SP-3: verification of the Save Password fix

Date: 2026-12-04. Branch `feat/ui-test-save-password`. Code under test: commit `49f16ec` plus the comment-only edits in this
commit (two stale "KNOWN FLAKY (backlog B-5)" comments). Every UI run used `scripts/ui-test.sh`, simulator iPhone 17 iOS 27.2.
`--workers 2` means a fresh simulator clone per run, so the test runs FIRST on the clone. The Screenshots plan was NOT run.

## 3a. The four named tests, alone, first on a fresh clone, five runs each

| Test | Runs | Result | Wall time of each run | Test time of each run |
|---|---|---|---|---|
| `ListDetailStatesUITests/testLST10_emptyCanAdd_cardAndAddTheFirstItem` | 5 | 5 passed | 59, 71, 56, 71, 54 s (311 s total) | 14.7, 20.6, 15.5, 18.8, 15.5 s |
| `ListDetailScreenUITests/testBuyOpensRecordPurchaseForThatItem` | 5 | 5 passed | 63, 53, 51, 55, 51 s (274 s total) | 15.8, 15.6, 13.9, 16.4, 13.8 s |
| `ItemStatusIdentifierUITests` (1 test) | 5 | 5 passed | 62, 52, 52, 63, 63 s (293 s total) | 15.1, 15.2, 13.0, 15.0, 14.6 s |
| `DashboardScrollKeptUITests/testDSH12_scrollPositionIsKeptWhenTheDensityChanges` | 5 | 5 passed | 89, 61, 61, 59, 60 s (331 s total) | 23.4, 20.7, 19.1, 19.2, 21.0 s |

20 of 20 passed, none with a Save Password interruption. Before the fix, the same four failed or were flaky when first on a clone.
Before the fix, run alone on a fresh clone, the DSH12 test failed with "the page did not scroll" (the recording shows the sheet
over the dashboard).

## 3b. The Full plan, once

`scripts/ui-test.sh Full` (3 workers, commit `49f16ec`): 137 passed, 1 failed, 2 skipped, 887 s wall, 140 tests.
The failure: `DashboardStateUITests/testDSH10_stale_failedRefreshShowsBannerKeepsDataAndRetryClearsIt` ("the stale banner did not appear
after a failed refresh"). The recording of that failure shows the dashboard with no sheet and no stale banner, on the signed-in
path (no login form at all), so it is NOT the Save Password cause; it is the B-7 pattern (passes alone, fails under the full
parallel load). I did not repeat the plan. Re-run alone with `--only`: it passed (62 s wall, 3 workers; and it also passed alone at
2 workers, 58 s, before the Full run). Compared with the last whole-plan run recorded in the LST1 handoff (134 passed, 2 failed,
2 skipped), the two earlier known-red tests `testDSH11_loading_skeletonThenContent` and
`DashboardDensityUITests/testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity` passed in this run, as did LST-10 and the
DSH12 scroll test; one run is not proof those two are fixed.

Skipped: 2 (the previous run also had 2; I did not check that they are the same two, or why they skip).

## 3c. A list-opening tap as the first action of a fresh clone

Covered by the 3a runs: each run starts a fresh clone, the test opens a list from the dashboard as its first action
(`testLST10_...`, `testBuyOpens...`, `ItemStatusIdentifierUITests`), and all 15 of those runs passed. No new throwaway check was
needed. The plan for the Screenshots category was not run.

## 3d. B-7 intermittents after the fix (alone, fresh clone, 2 workers)

- `testDSH10_...`: passed (58 s). Failed once in the Full run (see 3b), not caused by the sheet.
- `testDSH14_largeText_accessibility5DarkLayoutHoldsInEveryDensity`: passed (75 s) after failing before the fix ("the plus button
  is not reachable at the largest text size"; the pre-fix recording did not show the sheet). One pass is not enough to say whether
  the sheet or something else caused it.

## 3e. Sign-in time saved

Measured with a throwaway test on one fresh clone (deleted, not committed); numbers appended to `Docs/process/ui-test-timing.md`.
Real form (launch, type, tap, sheet dismissed, dashboard shown): 15.99 s cold, 11.05 s warm. Signed-in launch to dashboard:
6.17 s cold, 5.38 s warm. Saved about 9.8 s cold and about 5.7 s warm per sign-in, on top of removing the failures.
Whole-plan speed-up is not claimed: 887 s for 140 tests is not comparable to the 430 s measured on 2026-12-02.

## Not done or partial

- DSH14's earlier failure is not explained (one pass after the fix); B-7 stays open for it and for DSH10 under load.
- The two skipped tests of the Full plan were not examined.
- The earlier full-plan wall time of 430 s was before this plan grew; no like-for-like Full comparison exists.
- No real-login coverage beyond `SignInSmokeUITests`, `ResetStateUITests`, `DashboardStateUITests/testDSH11...`, the FullError classes and the
  E2E lane (not run here; E2E needs the local API instance).
