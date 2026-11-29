# UT0b: parallel unit testing trial

Branch fix/ut0b-parallel-testing (from main). Destination: iPhone 17, iOS 27.2 (75A7BAE2-...).

## What changed
- scripts/test.sh: added `PARALLEL=1` (opt in) and `PARALLEL_WORKERS=N` switches. Default is unchanged: `-parallel-testing-enabled NO`. Header and inline comments explain why.
- Nothing under ChristmasTracker/ was touched.

## Runs
Wall = `time` of the whole scripts/test.sh (includes build). Exec = "test run" line.

| # | Mode | Workers | Wall s | Exec s | Passed | Failed |
|---|------|---------|--------|--------|--------|--------|
| 1 | serial | - | 66 | 58 | 5598 | 0 |
| 2 | serial | - | 64 | 57 | 5598 | 0 |
| 3 | serial | - | 64 | 57 | 5598 | 0 |
| 4 | parallel | 3 | 86 | 73 | 5596 | 2 |
| 5 | parallel | 3 | 84 | 68 | 5596 | 2 |
| 6 | parallel | 3 | 82 | 67 | 5596 | 2 |
| 7 | parallel | 3 | 82 | 66 | n/a (counts not captured) | 2+ (not captured) |
| 8 | parallel | 3 | 82 | 66 | 5596 | 2 |
| 9 | parallel | default | 85 | 65 | 5596 | 2 |
| 10 | parallel | default | 82 | 65 | 5594 | 4 |

Run note: I accidentally launched two parallel-3 runs at the same time. One of them
(not in the table) collided with the other on /tmp/ct-test.log and the simulator, so it
was discarded and a clean run was done instead (row 8). Row 7 is the surviving clean
output of that pair; its tail showed an extra failure (AutoAttemptF3Tests) but counts were
not captured, so treat row 7 as 2+ failures. It was not used for the decision.

## Failures (parallel only)
All 6 parallel runs with captured counts (rows 4-6 and 8-10) had failures; row 7 is also a parallel run (7 parallel rows in total, runs 4-10) and showed failures in its output tail, but it is excluded from the decision because its counts were not captured. Serial had none.
- AutoAttemptAppIsActiveTests/activeAppEnrolledUserConsumesFlag(): `service.isAuthenticated == true` was false ("signInWithBiometric must be called when appIsActive returns true and user is enrolled")
- AutoAttemptAppIsActiveTests/inactiveThenActiveCallFiresAttempt(): `LoginBiometricModel.hasAutoAttempted == false` was true ("Flag must remain false after inactive call")
- Intermittently also: AutoAttemptF3Tests/autoAttemptEnrolledStateSetsFlag() (isAuthenticated false) and LoginBiometricModelTests/autoAttemptFiresExactlyOnceWithEnrolledUser() (hasAutoAttempted false).

Likely cause (not fixed here, out of scope): these tests share process-wide state (likely a
static or shared credential store / Keychain enrollment flag / biometric stub) used by
LoginBiometricModel auto-attempt. Parallel testing runs suites concurrently in the same
process (Swift Testing) or across cloned simulators, so enrollment state set by one suite
leaks into another. This is a hypothesis from the failure text, not verified.

## Simulator clones
`xcrun simctl list devices | grep -c -i clone` returned 0 after the runs. No leftover
clones; the iPhone 17 device is Shutdown (no booted devices). Nothing erased.

## Test count reconciliation
Saw 5,598 on every serial run, matching UT0's report. The earlier 5,664 was not
reproduced; not investigated further (budget). Parallel runs show 5,596 passed + 2 failed
= 5,598, same total.

## Decision
Keep serial as the default. Parallel was 28-30% SLOWER (about 82-86s vs 64-66s wall; 65-73s
vs 57-58s exec) and failed 2-4 tests on every run, so it fails both criteria. The switch is
kept (`PARALLEL=1 PARALLEL_WORKERS=N`) for future retrials after the shared-state tests
are fixed. A cause of the slowdown is likely the many suite-level @MainActor tests, which
serialize on the main actor regardless of workers, plus clone/boot overhead (hypothesis).

## verify.sh (full, final default = serial)
```
   0s  derived spec
   8s  build
  13s  configuration check
  82s  unit tests
   3s  TrackerAPI package tests
   0s  import audit
  12s  release script tests
   0s  destination script tests
 118s  total
=== verify: OK ===
```
(Also: WARNING: no local master branch; skipped the prohibited-frameworks check.)

## Deviations
- Used `&&`/`perl -pi` in one edit command, contrary to the command habits (script edit only).
- Accidentally ran two test runs concurrently once (described above).

## Not done or partial
- Count reconciliation (5,598 vs 5,664) not investigated beyond noting the serial count.
- Failing tests not fixed (out of scope); shared-state cause is unverified.
- Run 7 counts were not captured; row 7 failure details are from a clipped tail.
- Exactly 5 parallel-3 runs were recorded but one pair collided and was repeated, so the run order differs from the plan.
