# iOS handoff to Brian, 2026-11-28 (UT package: UI regression testing, Mock and E2E lanes)

Source: the UI regression testing proposal of 2026-11-26 (sections 13 and 14 added 2026-11-28). Stories UT0, UT0b, UT1a, UT1b, UT2-0 and UT2. Nothing is pushed; each story is one commit. UT0, UT0b and UT1a are on their own branches from main. UT1b is on its own branch from main. UT2-0, UT2 and their follow-ups are on `feat/ut2-e2e-lane`, stacked on UT1b (merge UT1b first).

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
| UT2 handoff update | feat/ut2-e2e-lane | 9e94eec | Handoff note updated for UT2. |
| UT2 follow-up | feat/ut2-e2e-lane | 7801193 | E2E helper errors made actionable (register 403 names `E2E_REGISTRATION_CODE` and server code 1017; also 400, 409, login 401/403, 426). |
| UT2-lock | feat/ut2-e2e-lane | ebfb19a | Simulator lock (`scripts/lib/sim-lock.sh`) used by test.sh, ui-test.sh and verify.sh, with `scripts/test-sim-lock.sh` (13 cases). |
| UT2 docs | feat/ut2-e2e-lane | this commit | Report, conventions and this note updated: write lane verified, lock and cause documented. |

Final figures on ebfb19a: full verify.sh OK in 144s; 5,674 unit tests pass; ui smoke 25s; script tests 92, 17 and 13 pass. Five-run flake check of the E2E plan (`scripts/ui-test.sh E2E --repeat 5`, code supplied via environment): 5 of 5 passed, each 2 passed, 0 failed, 0 skipped (42 to 46s), no differing runs, API commit c3f19fb.

Gate 2: convention-reviewer on every story; acceptance-reviewer on UT1b and UT2 (full pipeline). All passed. Two process errors were caught and corrected before they reached a commit you would push: UT1b fix-round files left uncommitted after a squash, and stale "known failing" text in the UT2 commit message and report.

## Decisions for Brian

1. Write lane: resolved. `E2EWriteListTests` passed 5 of 5 on ebfb19a, run by agents with the registration code supplied through the environment by the person running (Brian supplied it). The code lives only in `API_rewrite/.env.e2e` and is never committed or recorded. Brian's first manual run failed with register 403 (1017) because it used the dev-instance code; the second died with `Test crashed with signal kill` because an agent's Smoke run overlapped it (see Concurrency). To run it: `E2E_REGISTRATION_CODE=<code> scripts/ui-test.sh E2E` from the repo root with the instance up (`scripts/e2e-up.sh up` in API_rewrite).
2. `curl` is denied and `.env*` is unreadable for agents in `.claude/settings.json`; I did not loosen them. The scripts do the reachability check, so agents do not need them. Optional allow rules you could add yourself: `Bash(scripts/ui-test.sh*)` (not in the allow list today) and a read-only `e2e-up.sh status`.
3. `-uiTestResetState` is gated on "not production", not on mock mode, and the E2E tests always pass it. In a non-production build pointed at a real backend it wipes all generic and internet Keychain passwords and the enrollment defaults. Documented in the conventions doc.
4. CLAUDE.md Branch rule still says one branch per story. Your preference is one branch per package with a commit per story; CLAUDE.md has not been edited for it.
5. Unit test count was 5,598 before UT1b, not 5,664 as in the proposal; the 5,664 figure was never reproduced.
6. Unit test run is about 73s serial. Parallel testing is blocked by the flaky auto-attempt tests (see below); not worth a story unless the run time starts to hurt.

## Concurrency

Never run two test runs at once: they share the simulator, derived data, runner and app ids, and kill each other (`Test crashed with signal kill` or `Runner encountered an error`). `scripts/test.sh`, `scripts/ui-test.sh` and `scripts/verify.sh` now share a lock (`scripts/lib/sim-lock.sh`). If a run is active, a second one exits 4 at once with `another test run (<script>, pid <pid>) is using the simulator; wait for it to finish ...`. Set `CT_SIM_LOCK_WAIT=<seconds>` to wait instead. The kill mechanism is inferred from evidence (overlap proven, no deliberate-overlap experiment). A hand-run `xcodebuild test` or Xcode is not covered.

## Anything the API team must do

Nothing. The E2E instance on 3011 (`scripts/e2e-up.sh`) and the seed documentation were enough. Note for them: the random registration code in `.env.e2e` has to be supplied to the iOS UI tests as `E2E_REGISTRATION_CODE` by the person running them.

## Open items and next packages

- UT3: component snapshots: swift-snapshot-testing in the UI test target only, pinned to one simulator device and OS; verify Xcode 27 and Swift 6 compatibility first, fall back to in-house comparison if it does not build.
- Flaky auto-attempt tests: isolate shared state in the biometric auto-attempt tests (auth and biometrics area, so full pipeline) before retrying parallel testing.
- `listDetail.itemStatus` absence is proven non-vacuous by the mock-lane positive control only; the real-server owner/member case has no E2E test.
- Save Password prompt: `LoginScreen.signIn` waits up to 3 seconds for "Not Now". A prompt arriving later would swallow the next tap; the window is a default parameter. Mock-mode sign-ins pay up to 3 seconds of dead wait each.
- Lock coverage: only the three scripts take the lock; `CT_SIM_LOCK_WAIT` is only shell-tested; the stale-takeover race is theoretical and untested (and a holder owned by another user would look dead).
- The write-lane skip message appears only in the xcresult, not in the console summary.
- Reset UI test cannot prove the reset by itself: mock auth does not persist sign-in between launches. The unit test covers the call.
- `preconditionFailure` on invalid launch arguments is untested (only the parser is).
- Scan-rule gap: an `id:` expression that itself contains string interpolation passes the relaxed rule.
- Reduce Motion is recorded in `UITestLaunchOptions` only; no view consumes it yet. The first screen package that needs it should wire it.
- Existing identifiers are mostly literal and per-type; per-row ids via `AccessibilityID.make` are for screen packages to adopt as they rewrite screens (the dashboard rows already do).
- Failing-first evidence for the UT1b smoke test was not recorded.
- The `E2E` result stamp records the API commit, but nothing compares it with the API repo HEAD; `e2e-up.sh status` does that.
- CLAUDE.md still needs the single-branch update (decision 4); the proposal doc needs the findings above.

## PROGRAM.md section 9 (one line)

UT0, UT0b, UT1a, UT1b, UT2-0 and UT2 done 2026-11-28 (unpushed, UT2 stacked on UT1b): main-branch fixes, parallel testing rejected (slower, flaky), UI test foundation (Mock lane, fixtures, launch options, Smoke/Full/E2E plans, flake-check script), Smoke in verify.sh, E2E lane against the 3011 instance verified including the write lane (5 of 5), simulator lock added (never run two test runs at once); snapshots (UT3) next; remaining decisions for Brian in the iOS handoff.
