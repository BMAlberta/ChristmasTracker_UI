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
                            (write test skipped, never executed by agents)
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
- The write test (E2EWriteListTests) has never been executed: it skips because E2E_REGISTRATION_CODE
  is not provided to agents. The throwaway-user path is unverified.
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
- The write test (E2EWriteListTests) is still never executed by agents (no registration code); the
  throwaway-user path remains unverified.
- Real-server `listDetail.itemStatus` presence is still unchecked (only the mock positive control).
