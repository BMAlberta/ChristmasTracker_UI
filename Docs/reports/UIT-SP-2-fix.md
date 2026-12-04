# UIT-SP-2: stop the Save Password sheet in UI-test mode

Date: 2026-12-04. Branch `feat/ui-test-save-password`. Diagnosis: `Docs/reports/UIT-SP-1-diagnosis.md`.

## Choice and why

Option 1 of the brief (sign in WITHOUT the credential form in the mock lane), as the diagnosis recommended: the sheet appeared on
every form sign-in (4.6 s cold, 2.7 s warm), so a wait cannot be both reliable and cheap, and options 2 (needs a production
`LoginView` edit) and 3 (per-clone simulator setting; clones are created and removed by xcodebuild per run) do not fit.

## What changed

App (non-production seam, smallest possible; `LoginView.swift`, `ChristmasTrackerApp.swift` and every `.pbxproj` untouched):
- `App/UITestSupport/UITestLaunchOptions.swift`: `var signedIn = false`; the valueless flag `-uiTestSignedIn` sets it. It is
  parsed after the production guard, so production still returns `.none`. Header flag list updated.
- `App/UITestSupport/UITestSigningInView.swift` (new): a neutral placeholder (token background colour and a `ProgressView`,
  identifier `uiTest.signingIn`) whose `.task` calls the existing `AuthenticationService.login` once as the mock user
  `test@example.com` (the same user the tests typed into the form, so fixtures see user id `mock-test`). Nothing is logged.
  `AuthenticationService` restores nothing at init (tokens are in memory), so a relaunch without `-uiTestResetState` always
  starts signed out; the `isAuthenticated` guard makes the task a no-op otherwise.
- `ContentView.swift`: one extra branch: `else if UITestLaunchOptions.current().signedIn { UITestSigningInView() }` before
  `LoginView()`. With the flag false the view tree is the same as before.

UI tests (`ChristmasTrackerUITests/`):
- `UITestLaunch.swift`: `signedIn:` parameter on `arguments` and `launchApp`; `relaunchKeepingState` passes `signedIn: true`.
  E2E arguments unchanged.
- `DashboardUITestCase.swift`: `launchDashboard` passes `signedIn: true`; `signInAndWait` skips the form for a signed-in
  launch. COMMENT-ONLY EDIT (marked): the stale "KNOWN FLAKE" comment on `openListDetail` was replaced by a two-line note.
- `DashboardScreenshotPackUITests.swift`: the one launch that goes on to `signInAndWait` passes `signedIn: true` (one argument;
  edit to the launch call only, so the Screenshots plan also skips the form).
- `Pages/LoginScreen.swift`: the unconditional 3 s `dismissSavePasswordPromptIfPresent` is gone. `signIn(email:password:
  expectsSavePasswordSheet: = true)` now waits (event based, up to 20 s) for the sheet's "Not Now" button, taps it and waits
  until it no longer exists; if the sheet never appears it continues. Used by the tests that exist to test the real form
  (`SignInSmokeUITests`, `ResetStateUITests`, `DashboardStateUITests` line 51, `DashboardFullErrorUITests`,
  `FullErrorReachabilityUITests`, `FullErrorScreenshotPackUITests`) and the E2E lane. No sleep, no blind tap, NO
  `addUIInterruptionMonitor` anywhere.

Unit tests: `UITestLaunchOptionsTests` (5 new tests: absent, alone, with others, production ignored, not swallowed by a preceding
value flag) and `LoginViewContentTypesPinnedTests` (new file: `LoginView.swift` still has one `.textContentType(.emailAddress)`,
two `.textContentType(.password)` and no `uiTest`/`UITestLaunchOptions` text).

Primer tests: none existed (searched the UI test target for "primer"; the only "primer" advice was in docs), so none were removed.
No other test body or assertion changed.

## Results of this step

- Unit: `UITestLaunchOptionsTests` 49 passed, `LoginViewContentTypesPinnedTests` 2 passed, 0 failed.
- `scripts/build.sh`: BUILD SUCCEEDED.
- `scripts/ui-test.sh Smoke` (real form + new deterministic dismissal): passed, 89 s wall.
- `scripts/ui-test.sh Full --only ListDetailStatesUITests/testLST10_emptyCanAdd_cardAndAddTheFirstItem --workers 2` (fresh
  clone, signed-in path, first on the clone): passed, 61 s wall, 16.5 s test time (it was about 36 s of mostly wait and typing
  in the diagnosis runs).
- `scripts/ui-test.sh Full --only ResetStateUITests --workers 2` (fresh clone, real form): passed, 87 s wall.

## Deviation to know about

During implementation a Smoke run and an LST10 run FAILED with the app launching into the list detail scenario host
(`listDetail.root`, "Mia's Christmas") instead of the login or dashboard, even when the app was launched by hand with no
arguments. I could not find a cause in source. Stashing the six tracked code files, running Smoke on clean `HEAD` (passed), and
then restoring them and re-running with IDENTICAL code (passed) showed it was stale build products in `/tmp/ct-derived`
(the implementer had reinstalled the app by hand and built in parallel), not the change. Not proven beyond that; if it
recurs, delete `/tmp/ct-derived` and rebuild.

## Not done or partial

- `Docs/process/ui-test-conventions.md` still describes the Save Password flake (lines ~171-174, ~224-228) and its launch
  argument table does not list `-uiTestSignedIn`; that file is outside this package's allowed touch list, so Brian should update it.
- The "KNOWN FLAKY (backlog B-5...)" comments in `ListDetailStatesUITests.swift` (~112) and `ListDetailSheetsUITests.swift`
  (~86) are stale; they are handled in the verification step once the runs prove it.
- `UITestSigningInView` is compiled into the production target and holds the mock credential string; it is inert in production
  (the flag is dropped by `parse`) and matches what the tests type into the form. A `#if` guard would be a later hardening.
