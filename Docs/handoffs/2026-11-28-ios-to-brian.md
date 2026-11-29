# iOS handoff to Brian, 2026-11-28 (UT package: UI regression testing foundation)

Source: the UI regression testing proposal of 2026-11-26 (sections 13 and 14 added 2026-11-28). Stories UT0, UT0b, UT1a and UT1b. Nothing is pushed; each story is one commit on its own branch (all branched from main).

## Contract issues found

None. contract/STATUS.md says CONFORMANT. No networking, API model or contract work was done; the Mock lane needs no server.

## What changed

| Story | Branch | Commit | Result |
|---|---|---|---|
| UT0 | fix/ut0-main-rename-and-test-speed | 18a7412 | `master` to `main` in verify.sh, release.sh, test-release.sh and the CLAUDE.md Branch rule. verify.sh now runs the prohibited-frameworks check (it was skipping). Diagnosis: test.sh forces `-parallel-testing-enabled NO`, and about 190 test files carry a suite-level `@MainActor`. |
| UT0b | fix/ut0b-parallel-testing | 4b8eefd | `PARALLEL=1` and `PARALLEL_WORKERS=N` switches in test.sh. Serial stays default: parallel was 28 to 30% slower (82 to 86s against 64 to 66s) and failed 2 to 4 tests on every run (AutoAttemptAppIsActiveTests, AutoAttemptF3Tests, LoginBiometricModelTests). |
| UT1a | chore/ut1a-ui-test-audit | c5be779 | Audit report only. GO for UT1b. Findings: scheme skipped the UI target, identifiers sparse (36 lines in 11 production files), default mock data lacked viewer, archived, empty and near-limit scenarios, E2E base URL had no override. |
| UT1b | feat/ut1b-ui-test-foundation | b642f73 | Mock-lane foundation: launch options (`-uiTestAnimationsOff`, `-uiTestDynamicType`, `-uiTestAppearance`, `-mockFixture`, `-uiTestResetState`; typos stop the app in non-production), `MockFixture` (standard, allListScenarios, budgetNearLimit, emptyLists), `AccessibilityID.make` for data-id identifiers (scan rules relaxed only for that form), Smoke, Full and Unit test plans, `scripts/ui-test.sh <plan> [--repeat N]` with commit-stamped results, `Docs/process/ui-test-conventions.md`. 5,661 unit tests pass; Smoke green 5 of 5 (20 to 23s each); Full green (2 tests); verify.sh OK (110s). |

Gate 2: convention-reviewer on all four; acceptance-reviewer on UT1b (full pipeline). All passed. Gate 2 caught one process error on UT1b (fix-round files left uncommitted after a squash); it was amended into the story commit and verified from the commit itself.

## Decisions for Brian

1. UI tests are not part of `verify.sh`. Add Smoke to it, or keep `ui-test.sh Smoke` as a separate gate? (about 20s per run)
2. `-uiTestResetState` is gated on "not production", not on mock mode. In a non-production build pointed at a real backend it wipes all generic and internet Keychain passwords and the enrollment defaults. Documented in the conventions doc; change only if you want it mock-only.
3. CLAUDE.md Branch rule still says one branch per story. Your 2026-11-28 preference is one branch per package with one commit per story; CLAUDE.md has not been edited for it.
4. Unit test count is 5,598 before UT1b, not 5,664 as in the proposal. The 5,664 figure was never reproduced.

## Anything the API team must do

Nothing now. For UT2 (E2E lane) the iOS app needs the 3011 E2E instance (3000 is the manual-testing instance; 3010 is the Debug default in Config-Debug.xcconfig) reachable from the simulator, a documented way to create a throwaway user per test, and seed documentation for the read-only lane personas.

## Open items and next packages

- UT2: E2E lane: base-URL override launch argument, throwaway-user helper, one contract-proving test against 3011.
- UT3: component snapshots: swift-snapshot-testing in the UI test target only, pinned to one simulator device and OS; verify Xcode 27 and Swift 6 compatibility first, fall back to in-house comparison if it does not build.
- Flaky auto-attempt tests: isolate shared state in the biometric auto-attempt tests (auth and biometrics area, so full pipeline) before retrying parallel testing.
- Reset UI test cannot prove the reset by itself: mock auth does not persist sign-in between launches. The unit test covers the call; an end-to-end proof needs a persisting fixture.
- `preconditionFailure` on invalid launch arguments is untested (only the parser is).
- Scan-rule gap: an `id:` expression that itself contains string interpolation passes the relaxed rule.
- Reduce Motion is recorded in `UITestLaunchOptions` only; no view consumes it yet. The first screen package that needs it should wire it.
- Existing identifiers (36 lines, 11 files) are literal and per-type; per-row ids via `AccessibilityID.make` are for screen packages to adopt as they rewrite screens.
- Failing-first evidence for the UT1b smoke test was not recorded.
- CLAUDE.md and the proposal still need the parallel-testing and single-branch updates above.

## PROGRAM.md section 9 (one line)

UT0, UT0b, UT1a, UT1b done 2026-11-28 (unpushed): main-branch fixes, parallel testing rejected (slower, flaky), UI test foundation with Mock lane, fixtures, launch options, Smoke and Full plans and a flake-check script; E2E lane (UT2) and snapshots (UT3) next; 4 decisions for Brian in the iOS handoff.
