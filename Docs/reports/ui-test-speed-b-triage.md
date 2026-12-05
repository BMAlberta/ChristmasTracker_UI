# ui-test-speed-b triage: three failures from the measurement runs on bea38e8

Solo mode, branch feat/speed-pass-b. Result files are under `build/ui-test-results/` (gitignored). The pre-package comparison ran in a
separate git worktree of af94ad6 at `/tmp/ct-wt-af94ad6` (not under `$CLAUDE_JOB_DIR/tmp`: a command hook blocks any path containing
`.claude/`). The worktree shares the sim lock and `/tmp/ct-derived`, so it rebuilt there (about 2 minutes). It is removed at the end.

## Summary

| Item | Failure | Root cause | Package-caused? | Action |
|---|---|---|---|---|
| A | 6 of 7 Purchase pack tests, full matrix, `buy.cost` has no keyboard focus | At accessibility5 the pinned bottom bar covers the cost field until the sheet is scrolled; the tap lands on the disabled Record button | No. The pack was never run in the full matrix before ("compiled, never run", LST1-9-ui-matrix.md); the sheet and pack are unchanged by the package | Test fix in `BuySheetScreen.typeCost` (scroll until the field is above the bar). Product question open |
| B | DSH11 skeleton "did not appear" | Race: the sign-in helper waits for and dismisses the Save Password sheet (2.7 to 4.6 s after the tap), the skeleton is only held 4 s | No. Fails 3 of 3 at af94ad6 under 3 workers | Test now launches signed in (no form, no sheet) |
| C | ERR1 "Retry did not load the lists" | Same sign-in-form path (Save Password sheet) under load; exact step not proven | No. Fails 3 of 3 at af94ad6 under 3 workers | Test now launches signed in |

New observation during the verification of B and C (not fixed, recorded below): `DashboardStateUITests/testDSH10_stale...` and
`FullErrorReachabilityUITests/testRetryReachableAtAccessibility5_dashboard` fail under 3 workers.

## A. ListDetailPurchaseScreenshotPackUITests in the full matrix

Evidence. The full-matrix run `bea38e8261-Screenshots-20261204-193534.txt`: `passed=41 failed=6`, the 6 are budgetCheck, confirmInFlight,
errorBanner, overPurchaseNote, toast, typedCost (sheetEmpty passes: it never types).

Isolation (`CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_typedCost --workers 1`):
fails at 1 worker too (54 s), so it is not parallelism. Mode: the xcresult activity list shows `light` (5 shots) and `dark` (5 shots) complete,
then the `accessibility5` launch fails at `Type '20' into "buy.cost"`. So it is mode-dependent: accessibility5 (light) is the first mode to fail
(accessibility5-dark was never reached).

Raw failure text:
```
Failed to synthesize event: Neither element nor any descendant has keyboard focus. Event dispatch snapshot: TextField, {{205.0, 625.0}, {169.0, 71.0}}, identifier: 'buy.cost', label: 'Total cost', placeholderValue: '0.00'
```
The hierarchy dump at the failure has no keyboard, the `buy.cost` field at y 625 to 696 and the pinned bar's `buy.submit` ("Enter the total cost", Disabled)
at y 629 to 754: the field is under the bar. `isHittable` still said true (an experiment that scrolled only while `!isHittable` never swiped), so the
check has to be geometric.

Hypotheses checked: keyboard not connected in some clones (no: light and dark in the same run and clone type; the 1-worker run is the base sim, same
failure); modes filter changed in S2c (the diff of `ListDetailPurchaseScreenshotPackUITests.swift` between af94ad6 and bea38e8 is empty; only
`ListDetailScreenshotPackCase.modes` became light-only-by-default, which hides the accessibility5 mode, it did not cause it). Why the earlier belief
"it passed in the full matrix": `Docs/reports/LST1-9-ui-matrix.md` says these packs were compiled but never run, and none of the result files
before today contains the class run in the full matrix.

Fix (test code, within scope): `BuySheetScreen.typeCost` swipes the sheet up (max 4) while the field's bottom is under the top of `buy.submit`, then asserts
it is clear, then taps. At the default size nothing moves, so the light and dark shots and all other callers (`ListDetailPurchaseUITests`, `...PathsUITests`)
are unchanged. Not hiding: it does what a user has to do, and the assertion fails if the field can not be cleared.
Results after the fix: typedCost alone, full matrix, 1 worker: pass (79.9 s). Whole class, full matrix, 3 workers: `7 passed, 0 failed`, 657 s wall
(one class runs on one worker, so the 3 workers do not help it).

Open product question for a human: at accessibility5 the Record purchase sheet opens with the cost field hidden under the bottom bar (a user must
scroll first). The screenshot packs (and design review) will show it that way. Not a contract issue.

## B. DashboardStateUITests/testDSH11_loading_skeletonThenContent

Evidence: plan run `bea38e8261-Dashboard-20261204-195552.txt`: "dashboard.loading (the skeleton) did not appear". Isolated at bea38e8, 1 worker:
fails again (31.7 s). xcresult: sign-in tapped, "Not Now" found only after several slow element lookups and tapped, then 15 s of waiting for
`dashboard.loading`, never found.

Root cause: the test signs in through the real form. `LoginScreen.signIn` (UIT-SP-1, commit 49f16ec, before the package) waits up to 20 s for the
system Save Password sheet (measured 2.7 to 4.6 s after the tap, `ui-test-timing.md`) and dismisses it before returning. The skeleton is only held
`MockFixture.slowLoadDelay` = 4 s after the sign-in. So whether the skeleton is still up when the test first looks depends on the sheet's arrival time: a race.

Package-caused? No. At af94ad6 (before S1) the same single test passes alone (14.7 s: the sheet came early), but in the 3-worker run of the three
classes `DashboardFullErrorUITests`, `DashboardStateUITests`, `FullErrorReachabilityUITests` x3 it FAILED in all 3 runs
(`af94ad6c9a-Dashboard-20261204-205229.txt`: run 1 3 failed, run 2 2 failed, run 3 3 failed; DSH11 in each). The timing doc's earlier serial failure
(before UIT-SP-1) is the same family.

Fix: `UITestLaunch.launchApp(fixture: "dashSlowLoad", now:, signedIn: true)`, no form and no sheet, then the same waits as before (the skeleton, its
label, no content, then the content, then the skeleton gone). The test's subject is the loading state, not login, and the other dashboard tests already
launch signed in. After the fix: 3 of 3 pass in the 3-worker repeat (12.8 s, 18.3 s, ...).

## C. DashboardFullErrorUITests/testERR1_dashboard_failedFirstLoadShowsFullErrorStateAndRetryRecovers

Evidence: plan run: "Retry did not load the lists", 53.9 s. The xcresult of that run: the form sign-in, "Not Now" tapped, the full-error state shown, then the
final hierarchy still shows `dashboard.error` with the Retry button 20 s after the Retry tap. Isolated, 1 worker: PASSES at bea38e8 (14.2 s) and at af94ad6
(14.9 s). So it needs parallel load.

Root cause: unknown at the step level. Same entry path as B (form sign-in plus the Save Password sheet dismissal, which the other tests no longer
use), and it fails only under 3-worker load. What was NOT proven: whether the tap on Retry was swallowed, or the second repository call also failed.
No instrumentation was added.

Package-caused? No. At af94ad6 it failed in 3 of 3 runs of the same 3-worker set (see B). After switching the test to a signed-in launch it passed 3 of 3
runs in the same 3-worker set (8.9 s to 12.7 s).

Fix: launch signed in (same as B). This removes the sheet from the flow; it is a stability fix by evidence (6 of 6 failures before, 0 of 3 after), not an
explained root cause. If it comes back, instrument the call count of the `dashFullError` fixture.

## New observations (not fixed)

In the verification set on bea38e8 plus the fixes (`bea38e8261-Dashboard-20261204-204359.txt`, 3 workers, repeat 3), run 1 passed 6 of 6, runs 2 and 3
each failed the same two tests:
- `DashboardStateUITests/testDSH10_stale_failedRefreshShowsBannerKeepsDataAndRetryClearsIt`: "the stale banner did not appear after a failed refresh"
  (the pull to refresh happened, no banner). It passes alone at 1 worker (91 s run, pass). It did not fail at af94ad6 in 3 runs and passed in the original
  plan run, so I can not say it is pre-existing; it may be a scheduling effect (B and C now finish fast, so other tests land on busier clones). Both
  failing runs and the earlier ones share the fixture script `[ok, throws, ok]`, so a double initial load (call shifted) is a candidate, unproven.
- `FullErrorReachabilityUITests/testRetryReachableAtAccessibility5_dashboard`: "Retry is not hittable after 5 swipes up at accessibility5 (Dashboard)".
  Pre-existing: it also failed in 2 of 3 runs at af94ad6.
Neither was in the original plan failure list. Needs a human decision (investigate the fixture call-count under load, or accept as parallel flake).

## Commands and raw output (summary lines)

```
CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_typedCost --workers 1   (before fix)
  run 1: fail, 0 passed, 1 failed, 0 skipped, 91s, exit 65
(same, after the fix)                                         --- overall: pass --- (79.9 s)
CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailPurchaseScreenshotPackUITests --workers 3
  7 tests, wall 657s, --- overall: pass ---
scripts/ui-test.sh Dashboard --only DashboardStateUITests/testDSH11_loading_skeletonThenContent --workers 1   (bea38e8)  fail, 31.7 s
/tmp/ct-wt-af94ad6/scripts/ui-test.sh ... same test, workers 1                                              pass, 14.7 s
/tmp/ct-wt-af94ad6/scripts/ui-test.sh ... testERR1..., workers 1                                            pass, 14.9 s
scripts/ui-test.sh ... testERR1..., workers 1 (bea38e8)                                                     pass, 14.2 s
/tmp/ct-wt-af94ad6/scripts/ui-test.sh Dashboard --only DashboardFullErrorUITests --only DashboardStateUITests --only FullErrorReachabilityUITests --workers 3 --repeat 3
  run 1: fail passed=3 failed=3 | run 2: fail passed=4 failed=2 | run 3: fail passed=3 failed=3  (DSH11 and ERR1 in all three)
scripts/ui-test.sh Dashboard (same selection) --workers 3 --repeat 3   (bea38e8 + fixes)
  run 1: pass 6/6 | run 2: fail 4/6 | run 3: fail 4/6   (DSH10 and Reachability_dashboard; DSH11 and ERR1 pass)
scripts/ui-test.sh Dashboard --only DashboardStateUITests/testDSH10_stale... --workers 1                    pass (91 s)
```
verify.sh (after the three test edits): total 227s, unit tests 117s, ui smoke 56s, 31 script cases passed, `=== verify: OK ===`.

## Docs

`Docs/process/ui-test-conventions.md`: the Screenshots plan has THIRTEEN classes (4 dashboard, full error, components, 4 body, sheets, purchase, states), not
11; the stale "seven" and "last six" sentences are corrected (commit b99ce07). The "It attaches 43 named images from the first two packs" sentence below it
is still pre-split and was not rewritten.

## Not done or partial

- The Dashboard plan, the whole full-matrix Screenshots plan, repeat 2 and the name diff were not run (the caller runs them).
- A: accessibility5-dark of the Purchase pack was only exercised by the whole-class run (passed); no image review of the new scrolled typedCost/budgetCheck shots.
- C: step-level root cause unknown (see above). B and C fixes are validated by 3 runs in one 3-worker set, not by a whole-plan run.
- DSH10 and Reachability_dashboard failures under load: not diagnosed.
- The product question about the accessibility5 sheet layout is not decided.
- The worktree could not live under `$CLAUDE_JOB_DIR/tmp` (hook), so it was in `/tmp`.
