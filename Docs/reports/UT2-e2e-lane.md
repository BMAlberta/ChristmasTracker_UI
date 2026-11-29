# UT2: E2E lane

## UT2-0: run Smoke in verify.sh

### What changed
- `scripts/verify.sh`: new step "ui smoke" after the unit tests, running `scripts/ui-test.sh Smoke`
  once (no --repeat). Full run only; `--quick` prints "ui smoke SKIPPED (--quick)". A failure prints
  "UI SMOKE FAILED", sets FAIL=1, and ui-test.sh prints the failing test names under "first failures".
  The step shows in the timing table. Header comment updated. UI result storage is unchanged.
- Unit tests then UI plan run sequentially on the same destination; ui-test.sh reuses the booted
  simulator (boot is a no-op when already booted). No conflict seen.
- `Docs/process/ui-test-conventions.md` "Running": one paragraph added (full verify runs Smoke once;
  five-run flake check stays per-story).
- `scripts/verify.sh` mode is still 100755; `git diff main...HEAD --summary` shows no mode change for it.

### Commands and raw output
`scripts/verify.sh --quick` (ui smoke skipped; timings tail):
```
=== verify: ui smoke SKIPPED (--quick) ===
   0s  derived spec
   7s  build
  73s  unit tests
   1s  TrackerAPI package tests
   1s  import audit
  82s  total
=== verify: OK (quick mode, run the full gate before merge) ===
```
`scripts/verify.sh` (full):
```
=== verify: unit tests ===
--- tests: 5661 passed, 0 failed, 0 skipped ---
=== verify: ui smoke ===
--- ui test plan Smoke: 1 run(s), 23s wall ---
--- overall: pass ---
--- result file: build/ui-test-results/7be3a5640e-Smoke-20261128-220431.txt ---
=== test-release.sh: 92 passed, 0 failed ===
=== test-destination.sh: 17 passed, 0 failed ===
=== verify: step timings ===
   0s  derived spec
   7s  build
  13s  configuration check
  73s  unit tests
  24s  ui smoke
   2s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   1s  destination script tests
 133s  total
=== verify: OK ===
```

### Deviations
- The quick run was executed twice (first output was too large to read back; second piped to tail).
  Both passed.
- The prohibited-framework check warns "no local master branch" (pre-existing; skipped).

### Not done or partial
- The failure path of the new step (a failing Smoke test making verify fail) was not exercised; it
  follows the same pattern as the other steps.

## UT2

### What changed
- `UITestLaunchOptions`: `baseURL`, `-uiTestBaseURL` parsing (host-only http/https, trailing slash
  dropped; path, query, fragment, user info, empty host, missing scheme rejected), `effectiveBaseURL(configured:)`.
  `ChristmasTrackerApp` feeds `uiTest.effectiveBaseURL(configured: AppConfiguration.apiBaseURL)` to the
  real-mode generated client. Production parses to `.none`, so the override never applies there.
- `-apiModeOverride real`: `resolveAPIMode` honors "real"/"mock" in any environment except production
  (production always uses Info.plist). Read from `UserDefaults` (launch argument), so it works in
  Debug and QA. No change made. The E2E probe run confirmed the real client reaches http://localhost:3011.
- Identifiers: `dashboard.listRow` is now `AccessibilityID.make("dashboard.listRow", id: list.id)`;
  `listDetail.root` on the VStack inside the detail ScrollView (`.contain`, so it is an element);
  `listDetail.purchaseCount` on the Progress card (only built when `showsStatsCard`);
  `listDetail.itemStatus` on the combined ItemRow element, only while `statusMarker != nil` (the
  pill is `.ignore`, so an identifier on it would not surface). Visibility is still decided by
  `ItemRowState`/`showsStatsCard`; no role checks added.
- `ChristmasTracker/E2E.xctestplan` (E2EReadOnlyViewerTests, E2EWriteListTests) and its scheme entry.
- `scripts/ui-test.sh`: plan E2E: /livez check (exit 3), API commit from /tracker/v2/health, base URL,
  code provided yes/no in the result file, TEST_RUNNER_ env passthrough (values never printed), all
  skipped gives a loud line and exit 3. Other plans unchanged; mode 100755.
- `Docs/process/ui-test-conventions.md`: E2E lane section, `-uiTestBaseURL`, identifiers.

### Commands and raw output
```
scripts/build.sh      -> ** BUILD SUCCEEDED **
scripts/test.sh       -> tests: 5673 passed, 0 failed, 0 skipped   (5661 + 12 new)
scripts/ui-test.sh Smoke --repeat 5 -> run 1..5: pass, 1 passed; 22s 20s 21s 21s 21s; overall: pass
scripts/ui-test.sh Full  -> run 1: pass, 3 passed, 0 failed, 1 skipped, 56s, exit 0 (closing round)
                            Smoke, Reset, E2EReadOnlyViewerTests pass; E2EWriteListTests skipped
scripts/ui-test.sh E2E   -> run 1: pass, 1 passed, 0 failed, 1 skipped, 26s, exit 0
                            e2e: http://localhost:3011, api commit c3f19fb, registration code provided: no
                            (at that point the write test was skipped: no code was supplied; see
                            "UT2 closing round" for the later verified runs)
scripts/verify.sh        -> === verify: OK ===  (133s total; ui smoke 25s; unit 73s)
```

### Deviations
- First implementation round: E2EReadOnlyViewerTests failed with `The list detail screen did not
  appear`. After a real sign-in the system "Save Password?" sheet (Not Now / Save) appears and
  swallows the next tap (`row.tap()`). Fixed in the closing round: `LoginScreen.signIn` now dismisses
  the optional prompt with a bounded wait (up to 3 seconds) on `app.buttons["Not Now"]`, and does not
  fail if the prompt is absent. The E2E and Full plans now pass.
- Residual risk: a prompt that appears later than 3 seconds would still swallow a tap. The window is a
  default parameter of the helper and can be raised.
- Evidence the production side is right: a temporary probe (deleted, not committed) passed against the
  live instance (root shown, items visible, no status wording, zero `listDetail.itemStatus`, no
  `listDetail.purchaseCount`); a mock-mode probe found all three listDetail identifiers on an owner
  list with status markers.
- The verify.sh prohibited-framework check still warns "no local master branch" (pre-existing).

### Not done or partial
- (Superseded: the write test was later executed and passes, see "UT2 closing round".) At this point
  it skipped because E2E_REGISTRATION_CODE was not provided to agents.
- `listDetail.itemStatus` presence was checked only on a mock owner list; on the real server only the
  viewer-list absence case was checked (no real-server list with status markers was seen).
- The Reset test had not been run before this closing round; it passed in the Full run above.
- Residual 3-second Save Password window risk (see Deviations).

## UT2 follow-up (Gate 2 round)

### What changed
- W2: `UITestLaunchOptions.parse` records an invalid `-uiTestBaseURL` value as `-uiTestBaseURL=<invalid>`,
  never the raw value, so URL user info (for example `http://user:pw@host`) cannot reach the
  `preconditionFailure` message. The missing-value form stays `-uiTestBaseURL=<missing>`; other flags keep
  `<flag>=<value>`. `Docs/process/ui-test-conventions.md` notes this.
- Mock-lane positive control `ItemStatusIdentifierUITests` (Full plan only, not Smoke): checks the
  listDetail status and purchase-count identifiers on a mock owner list.
- Stale comments removed (test-writer's round).
- Correction to the test-writer's report: its Full run (4 passed, 1 skipped) skipped the WRITE E2E test
  (no registration code), not the E2E lane because the instance was down; the instance at
  http://localhost:3011 is up.

### Commands and raw output
```
scripts/build.sh      -> ** BUILD SUCCEEDED **
scripts/test.sh       -> tests: 5674 passed, 0 failed, 0 skipped
scripts/ui-test.sh Smoke --repeat 5 -> 5 x pass, 1 passed each; 25s 23s 22s 22s 22s; overall: pass
scripts/ui-test.sh Full  -> pass, 4 passed, 0 failed, 1 skipped, 72s
    SignInSmokeUITests, ResetStateUITests, ItemStatusIdentifierUITests, E2EReadOnlyViewerTests: Passed
    E2EWriteListTests: Skipped (E2E_REGISTRATION_CODE is not set)
scripts/ui-test.sh E2E   -> pass, 1 passed, 0 failed, 1 skipped, 27s (read-only pass, write skipped)
scripts/verify.sh        -> === verify: OK ===  (130s total; unit 5674 passed; ui smoke 25s)
```

### Deviations
- None beyond the above. The verify.sh prohibited-framework check still warns "no local master branch".

### Not done or partial
- (Superseded: the write test was later executed and passes, see "UT2 closing round".) At this point
  it still skipped (no registration code supplied to agents).
- Real-server `listDetail.itemStatus` presence is still unchecked (only the mock positive control).

## UT2-lock (simulator mutual-exclusion lock)

### What changed
- Cause: a write E2E test was SIGKILLed ("Test crashed with signal kill") when a second
  `scripts/ui-test.sh` run (Smoke) started on the same simulator, derived data path, runner id and
  app id. Solo runs pass.
- New `scripts/lib/sim-lock.sh` (`acquire_sim_lock <name>`): atomic `mkdir` of `/tmp/ct-sim.lock`
  (`CT_SIM_LOCK_DIR` overrides), owner pid and name stored inside, stale lock (dead pid) cleared,
  live holder gives one stderr line and exit 4, optional `CT_SIM_LOCK_WAIT=<s>` (poll every 2s),
  release by EXIT trap only by the owner (INT and TERM exit, which runs the trap).
- Nesting: the holder exports `CT_SIM_LOCK_OWNER=<pid>`; a child skips acquiring and releasing only
  if that pid is alive and is the pid stored in the lock dir.
- Applied in `scripts/test.sh`, `scripts/ui-test.sh` (after argument parsing and the E2E
  reachability check, so usage errors and exit 3 do not take the lock) and `scripts/verify.sh`
  (once at the start, full and --quick). `build.sh` and the release scripts are untouched.
- New `scripts/test-sim-lock.sh` (13 cases), run by verify.sh in the full run only, next to
  `test-destination.sh`.
- `Docs/process/ui-test-conventions.md`: new "Never run two test runs at once" section.

### Commands and raw output
- `scripts/test-sim-lock.sh`: `=== test-sim-lock.sh: 13 passed, 0 failed ===`
- End to end: `scripts/ui-test.sh Smoke` in the background; a second `scripts/ui-test.sh Smoke`
  while it ran printed
  `another test run (ui-test.sh Smoke, pid 97547) is using the simulator; wait for it to finish (UI test plans must never run concurrently)`
  and exited 4 immediately. The first finished undisturbed:
  `run 1: pass, 1 passed, 0 failed, 0 skipped, 24s, exit 0` / `--- overall: pass ---`.
- `scripts/test.sh` alone: `--- tests: 5674 passed, 0 failed, 0 skipped ---`; `ls /tmp/ct-sim.lock`
  afterwards: No such file or directory.
- Full `scripts/verify.sh`: unit tests 5674 passed, 0 failed; ui smoke pass;
  `=== test-release.sh: 92 passed, 0 failed ===`, `=== test-destination.sh: 17 passed, 0 failed ===`,
  `=== test-sim-lock.sh: 13 passed, 0 failed ===`, `=== verify: OK ===` (144s total).

### Deviations
- The lock is a plain directory with pid files, not `flock` (not available on stock macOS).
- A lock directory with no pid file after about a second is treated as stale.
- The verify.sh prohibited-framework check still warns "no local master branch".

### Not done or partial
- The lock only guards runs that go through these three scripts; a hand-run `xcodebuild test` or
  Xcode itself can still collide with a script run.
- The stale-lock takeover has a small theoretical race if two processes clear the same stale lock
  at the same instant; not tested.
- `CT_SIM_LOCK_WAIT` is verified only by the shell tests, not in a real UI run.
- (The write test was verified afterwards, see "UT2 closing round".)

### Deviations (added in review)
- The lock agent ran one interactive command with a `; echo "second exit=$?"` suffix, against the
  command habits. No effect on the result; disclosed here because the first report omitted it.

## UT2 closing round (write lane verified, cause of the crash documented)

### What happened
- Brian's first manual run of the write test used the dev-instance registration code and got
  `auth/register` 403 (REGISTRATION_CODE_INVALID, 1017). The E2E instance has its own code (see
  `Docs/process/ui-test-conventions.md`); no code value is recorded anywhere in the repo.
- His second run (correct code) died with `Test crashed with signal kill` at 23:29:03 while typing
  the password. A second `scripts/ui-test.sh` (a Smoke run by an agent, started 23:28:25) was running
  on the same simulator, derived data, runner id and app id: two overlapping runs.
- Read-only investigation: the overlap is proven by bundle start times and the unified log (two
  xcodebuild sessions launching the same runner within 200 ms). The mechanism of the kill is inferred;
  no deliberate-overlap experiment was run. Solo runs passed 3 of 3 (2 passed, 0 failed, 42 to 46s).
  An earlier `Runner encountered an error` on a Smoke run right after an E2E run had the same signature.
- Fixes: 7801193 made E2E helper errors actionable (register 403 names `E2E_REGISTRATION_CODE` and
  server error code 1017; also 400, 409, login 401/403, 426). ebfb19a added the simulator lock (see
  UT2-lock above). A second concurrent Smoke exited 4 within a moment; the first run passed undisturbed.

### Commands and raw output
```
scripts/verify.sh (on ebfb19a) -> === verify: OK ===  (144s; unit tests 5,674 passed; ui smoke 25s;
                                  script tests 92, 17, 13 passed)
scripts/ui-test.sh E2E --repeat 5   (registration code supplied as an environment variable)
  5 of 5 passed, each 2 passed, 0 failed, 0 skipped; 46s, 42s, 42s, 44s, 42s (216s wall)
  differing_runs: none; API commit c3f19fb; lock never hit
```
Without the code: the read-only test passes and the write test skips (exit 0). The skip message
`E2E_REGISTRATION_CODE is not set; skipping the E2E test that registers a user` appears only in the
xcresult, not in the console summary or result file.

### Convention review of UT2-lock: PASS with three warnings
1. The UT2-lock report section omitted the `; echo` deviation (now recorded above).
2. Stale takeover race (already disclosed); also `kill -0` on a process owned by another user fails
   with EPERM, so such a holder would look dead (acceptable on a single-user machine).
3. Cosmetic: test cleanup leaves an orphaned `sleep 30` for up to 30s; a TERM sent while blocked on a
   foreground xcodebuild is deferred until the child exits.

### Deviations
- None beyond the `; echo` item above.

### Not done or partial
- The kill mechanism is inferred from the evidence; no deliberate-overlap experiment was run.
- Save Password late-prompt risk: `LoginScreen.signIn` waits only 3 seconds for "Not Now".
- The lock guards only runs through test.sh, ui-test.sh and verify.sh; a hand-run `xcodebuild test`
  or Xcode can still collide. `CT_SIM_LOCK_WAIT` is only shell-tested.
- The `itemStatus` positive control exists only in mock mode (`ItemStatusIdentifierUITests`).
- There is no E2E owner/member case against the real server.
