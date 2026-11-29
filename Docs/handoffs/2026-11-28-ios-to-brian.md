# iOS handoff to Brian, 2026-11-28 (UT package: UI regression testing, Mock and E2E lanes)

Source: the UI regression testing proposal of 2026-11-26 (sections 13 and 14 added 2026-11-28). Stories UT0, UT0b, UT1a, UT1b, UT2-0 and UT2. Nothing is pushed; each story is one commit. UT0, UT0b and UT1a are on their own branches from main. UT1b is on its own branch from main. UT2-0 and UT2 are on `feat/ut2-e2e-lane`, stacked on UT1b (merge UT1b first).

## Contract issues found

None. contract/STATUS.md says CONFORMANT. The E2E read-only test ran against the 3011 instance (API commit c3f19fb) and the server agreed with the contract and the privacy matrix for the viewer case. No row was added to Docs/contract-issues.md.

## What changed

| Story | Branch | Commit | Result |
|---|---|---|---|
| UT0 | fix/ut0-main-rename-and-test-speed | 18a7412 | `master` to `main` in verify.sh, release.sh, test-release.sh and the CLAUDE.md Branch rule. verify.sh now runs the prohibited-frameworks check (it was skipping). Diagnosis: test.sh forces `-parallel-testing-enabled NO`, and about 190 test files carry a suite-level `@MainActor`. |
| UT0b | fix/ut0b-parallel-testing | 4b8eefd | `PARALLEL=1` and `PARALLEL_WORKERS=N` switches in test.sh. Serial stays default: parallel was 28 to 30% slower (82 to 86s against 64 to 66s) and failed 2 to 4 tests on every run (AutoAttemptAppIsActiveTests, AutoAttemptF3Tests, LoginBiometricModelTests). |
| UT1a | chore/ut1a-ui-test-audit | c5be779 | Audit report only. GO for UT1b. Findings: scheme skipped the UI target, identifiers sparse (36 lines in 11 production files), default mock data lacked viewer, archived, empty and near-limit scenarios, E2E base URL had no override. |
| UT1b | feat/ut1b-ui-test-foundation | b642f73 | Mock-lane foundation: launch options (`-uiTestAnimationsOff`, `-uiTestDynamicType`, `-uiTestAppearance`, `-mockFixture`, `-uiTestResetState`; typos stop the app in non-production), `MockFixture` (standard, allListScenarios, budgetNearLimit, emptyLists), `AccessibilityID.make` for data-id identifiers (scan rules relaxed only for that form), Smoke, Full and Unit test plans, `scripts/ui-test.sh <plan> [--repeat N]` with commit-stamped results, `Docs/process/ui-test-conventions.md`. |
| UT1b handoff | feat/ut1b-ui-test-foundation | 7be3a56 | First version of this note. |
| UT2-0 | feat/ut2-e2e-lane | 081453a | Full `verify.sh` now runs the Smoke plan once (about 24s); `--quick` skips it. |
| UT2 | feat/ut2-e2e-lane | 8705694 | E2E lane: `-uiTestBaseURL` (host-only http(s), invalid values reported as `<invalid>` without echoing, because they may carry credentials), E2E test plan, `ui-test.sh E2E` (reachability check inside the script, API commit and base URL stamped in the result file, registration code never echoed, exit 3 when unreachable or everything skipped), throwaway-user helper, per-row dashboard identifiers `dashboard.listRow.<list id>`, `listDetail.root`, `listDetail.itemStatus`, `listDetail.purchaseCount`, read-only viewer test (Vera sees item names and no gift activity), write test (new user creates a list), mock-lane positive control for the listDetail identifiers, Save Password prompt dismissed in `LoginScreen.signIn`. |

Final figures on 8705694: 5,674 unit tests pass; Smoke green 5 of 5 (22 to 25s each); Full: Smoke, Reset, positive control and read-only E2E pass, write E2E skipped; `ui-test.sh E2E`: read-only pass, write skipped; verify.sh OK (130s).

Gate 2: convention-reviewer on every story; acceptance-reviewer on UT1b and UT2 (full pipeline). All passed. Two process errors were caught and corrected before they reached a commit you would push: UT1b fix-round files left uncommitted after a squash, and stale "known failing" text in the UT2 commit message and report.

## Decisions for Brian

1. Run the write lane once yourself. The agents cannot read the E2E registration code (project deny rules block `.env*`), so `E2EWriteListTests` has never been executed. Start the instance (`scripts/e2e-up.sh up` in API_rewrite), then run `E2E_REGISTRATION_CODE=<code> scripts/ui-test.sh E2E` from the repo root. If it fails, the first suspects are the register request or response shape, the Create button staying disabled before the user loads, and dashboard refresh timing; the assertion text names the failing step.
2. `curl` is denied and `.env*` is unreadable for agents in `.claude/settings.json`; I did not loosen them. The scripts do the reachability check, so agents do not need them. Optional allow rules you could add yourself: `Bash(scripts/ui-test.sh*)` (not in the allow list today) and a read-only `e2e-up.sh status`.
3. `-uiTestResetState` is gated on "not production", not on mock mode, and the E2E tests always pass it. In a non-production build pointed at a real backend it wipes all generic and internet Keychain passwords and the enrollment defaults. Documented in the conventions doc.
4. CLAUDE.md Branch rule still says one branch per story. Your preference is one branch per package with a commit per story; CLAUDE.md has not been edited for it.
5. Unit test count was 5,598 before UT1b, not 5,664 as in the proposal; the 5,664 figure was never reproduced.
6. Unit test run is about 73s serial. Parallel testing is blocked by the flaky auto-attempt tests (see below); not worth a story unless the run time starts to hurt.

## Anything the API team must do

Nothing. The E2E instance on 3011 (`scripts/e2e-up.sh`) and the seed documentation were enough. Note for them: the random registration code in `.env.e2e` has to be supplied to the iOS UI tests as `E2E_REGISTRATION_CODE` by the person running them.

## Open items and next packages

- UT3: component snapshots: swift-snapshot-testing in the UI test target only, pinned to one simulator device and OS; verify Xcode 27 and Swift 6 compatibility first, fall back to in-house comparison if it does not build.
- Flaky auto-attempt tests: isolate shared state in the biometric auto-attempt tests (auth and biometrics area, so full pipeline) before retrying parallel testing.
- Write E2E test never executed (see decision 1). `listDetail.itemStatus` absence is proven non-vacuous by the mock-lane positive control only; the real-server owner/member case has no E2E test.
- Save Password prompt: `LoginScreen.signIn` waits up to 3 seconds for "Not Now". A prompt arriving later would swallow the next tap; the window is a default parameter. Mock-mode sign-ins pay up to 3 seconds of dead wait each.
- Reset UI test cannot prove the reset by itself: mock auth does not persist sign-in between launches. The unit test covers the call.
- `preconditionFailure` on invalid launch arguments is untested (only the parser is).
- Scan-rule gap: an `id:` expression that itself contains string interpolation passes the relaxed rule.
- Reduce Motion is recorded in `UITestLaunchOptions` only; no view consumes it yet. The first screen package that needs it should wire it.
- Existing identifiers are mostly literal and per-type; per-row ids via `AccessibilityID.make` are for screen packages to adopt as they rewrite screens (the dashboard rows already do).
- Failing-first evidence for the UT1b smoke test was not recorded.
- The `E2E` result stamp records the API commit, but nothing compares it with the API repo HEAD; `e2e-up.sh status` does that.
- CLAUDE.md still needs the single-branch update (decision 4); the proposal doc needs the findings above.

## PROGRAM.md section 9 (one line)

UT0, UT0b, UT1a, UT1b, UT2-0 and UT2 done 2026-11-28 (unpushed, UT2 stacked on UT1b): main-branch fixes, parallel testing rejected (slower, flaky), UI test foundation (Mock lane, fixtures, launch options, Smoke/Full/E2E plans, flake-check script), Smoke in verify.sh, E2E lane against the 3011 instance (read-only viewer test passes; write test written but not yet run, needs Brian's registration code); snapshots (UT3) next; 6 decisions for Brian in the iOS handoff.
