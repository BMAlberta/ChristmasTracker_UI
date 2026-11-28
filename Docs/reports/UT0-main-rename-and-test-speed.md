# UT0: main rename and unit-test speed diagnosis

Branch: fix/ut0-main-rename-and-test-speed (from main, clean tree). Solo mode, no new interface.

## What changed
- scripts/verify.sh: prohibited-frameworks check now diffs against `main`; falls back to `origin/main` if no local main; the warning only prints if neither exists (text: "no main or origin/main branch; skipped this check"). No warning printed in the full run.
- scripts/release.sh: default required branch `main`; `--allow-branch` help says "instead of main"; `--allow-unpushed` help says `origin/main`. The origin check derives from `required_branch`, so the logic follows. `grep -i master` on the script finds nothing.
- scripts/test-release.sh: git stubs (comment and two `echo`s) return `main`. No assertions referenced master text.
- CLAUDE.md: Branch rule paragraph only: base is main, branch from main, `gh pr create --base main`, "never push to main directly".

## Commands and raw output
- `scripts/test-release.sh`: `=== test-release.sh: 92 passed, 0 failed ===`
- `scripts/verify.sh` (full) raw summary:
```
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
   9s  build
  13s  configuration check
  65s  unit tests
  14s  TrackerAPI package tests
   1s  import audit
  13s  release script tests
   0s  destination script tests
 115s  total
=== verify: OK ===
```
Unit tests inside it: `5598 passed, 0 failed, 0 skipped`, `test run: 59s of test execution`.

## Diagnosis: why the unit suite runs serially
Measurements (this machine, today):
- scripts/test.sh alone: 5598 passed, test run 92s (first run after a build, cold).
- verify.sh full: test run 59s (unit step 65s wall).
- verify.sh --quick: test run 58s (the unit step is identical to the full run).
- The count is 5598 here, not the 5664 quoted in the brief (the brief likely counts cases differently); I did not reconcile it.

Most likely cause (high confidence, direct evidence): scripts/test.sh line 37 passes `-parallel-testing-enabled NO` to xcodebuild, and its header comment says "serially". That flag overrides the shared scheme (`ChristmasTracker.xcscheme` has `parallelizable = "YES"` on the test targets, so the scheme itself allows parallelism). With it off, Xcode runs one test process, and in that mode Swift Testing suites also run in a single runner. This is deliberate, not an accident.

Contributing factors (secondary):
- About 190 test files carry `@MainActor`, mostly Features/Purchases, Lists, Authentication, Statistics, PurchaseHistory, Budgets, LinkPreview, Version, Items, Children. Every test in those suites hops to the main actor, so even if parallelism were turned on, those suites serialize against each other on the main thread. Parallel testing would still help the non-MainActor suites and simulator-clone overhead might eat some of the gain.
- `.serialized` appears in only 4 files (APIModeTests, AutoAttemptF3Tests, LoginBiometricModelTests, BiometricFaceIDGapTests); negligible.
- The roughly 27s outside test bodies is consistent with per-test and per-suite startup, main-actor hops, and test discovery of about 500 suites in one process. I did not isolate how much is discovery versus hops; that needs an xcresult timeline.

Proposed fix (not applied):
1. Try `-parallel-testing-enabled YES` (optionally `-maximum-parallel-testing-workers 3`) in scripts/test.sh and compare wall time and flake rate over several runs. Parallel testing clones the simulator, so UI-less unit tests are fine, but tests touching shared state (UserDefaults, Keychain stubs, static singletons) may flake.
2. If gains are small because of `@MainActor`, narrow the annotation from suite level to the tests or helpers that need it.

Not applied because: scripts/test.sh is outside the UT0 scope list, the change is not trivially safe (shared-state flake risk across 504 suites), and my attempt to flip the flag temporarily for an A/B measurement was blocked by the permission classifier, so no parallel-mode number exists.

## Deviations
- Added an `origin/main` fallback with a small `BASE_REF` variable in verify.sh (requested as a sensible fallback).
- No parallel-mode A/B measurement (see above).

## Not done or partial
- Diagnosis is evidence-by-inspection plus serial timings; no parallel-enabled run, no xcresult timeline breakdown of the 27s non-test time, and the 5664 vs 5598 count difference is unreconciled.
- No simulator crash (PosterBoard) occurred.
- No changes under ChristmasTracker/ or to scripts/test.sh.
