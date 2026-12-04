# Handoff: ui-test-save-password-v1 (iOS to Brian)

Branch `feat/ui-test-save-password` (from main at a26b7e9, not pushed). Commits: `013a79f` diagnosis, `49f16ec` the fix, `79a7268` verification record, plus this handoff commit (backlog and this note). Reports: `Docs/reports/UIT-SP-1-diagnosis.md`, `UIT-SP-2-fix.md`, `UIT-SP-3-verify.md`. Timing: `Docs/process/ui-test-timing.md` (new section). Gate 2: convention-reviewer APPROVED (two non-blocking notes), acceptance-reviewer APPROVED (two non-blocking notes). Full pipeline path (auth, session surface).

## Contract issues found
None. No API, contract or generated-client code was touched.

## What changed
- Cause (measured): the system "Save Password?" sheet appears after EVERY sign-in through the real login form, about 4.6 s after the tap on a fresh clone and about 2.7 s on a warm one. The old 3 s wait in `LoginScreen.signIn` expired before it on a cold clone, so the next tap landed on the sheet.
- App seam (non-production, `LoginView.swift` untouched): `UITestLaunchOptions.signedIn` and the flag `-uiTestSignedIn` (ignored in production); `UITestSigningInView` signs in as the mock user without the form; one extra branch in `ContentView`.
- Tests: Dashboard and ListDetail bases, relaunches and the Dashboard Screenshots pack launch with `-uiTestSignedIn`. The tests that exist to test the real form (`SignInSmokeUITests`, `ResetStateUITests`, `DashboardStateUITests` DSH11, the three FullError classes, the E2E lane) use the real form and `LoginScreen.signIn` now waits event-based for "Not Now", taps it and waits until it is gone. No sleeps, no interruption monitor. No primer test existed, so none was removed. Two stale "KNOWN FLAKY (B-5)" comments were removed or replaced.
- Unit tests: 6682 passed (6675 before: +5 launch-option tests, +2 pinning the production login form's content types).
- Backlog: B-5 and B-5b closed with the cause; B-7 stays open with findings.

## Verified (UI runs, iPhone 17 iOS 27.2, fresh clones via `--workers 2`)
- Four named tests alone, first on a clone, 5 runs each: 20 of 20 passed (wall of a run 51 to 89 s).
- Full, once, 3 workers: 137 passed, 1 failed, 2 skipped, 887 s wall. The failure is `testDSH10_...` (pull to refresh, no sheet in the recording); it passes alone.
- Sign-in time: 16.0 s (form, cold) and 11.1 s (warm) against 6.2 s and 5.4 s for the signed-in launch.
- `scripts/verify.sh` OK after each commit. The Screenshots plan was NOT run.

## Not performed
- The Screenshots plan (about 36 minutes per category): not run by instruction.
- The E2E lane: needs the local API instance; the real-form sign-in change there is compiled but not run.
- A second Full run, and a like-for-like Full wall-time comparison (887 s for 140 tests is not comparable to the 430 s of 2026-12-02, before the LST1 classes).
- The two skipped tests of the Full plan were not looked at.

## Open risks
- The real-login path (typing into the form and the Save Password sheet) is now covered only by the few tests listed above and the E2E lane. A regression in the login form's behaviour would show in those, not in the Dashboard and ListDetail families.
- `UITestSigningInView` is compiled into the production target and holds the mock credential string; it is inert in production (the flag is dropped by `parse`). A `#if` guard would be a later hardening.
- B-7: `testDSH10` can still fail in a full parallel run, and `testDSH14` failed once before the fix with no sheet in its recording (it passed once after). Unexplained; left open.
- A Smoke run and an LST10 run failed during implementation with the app showing the list detail scenario host on launch; identical code passed afterwards. I attribute it to stale `/tmp/ct-derived` products (the agent had reinstalled the app by hand while building) but did not prove it. If it recurs, delete `/tmp/ct-derived` and rebuild.
- Pre-existing dirty files were left uncommitted and never staged (Package.resolved, three Docs/design files); the branch was created from a dirty tree at your choice.

## Anything the API team must do
Nothing.

## For you (not in this package's touch list)
- `Docs/process/ui-test-conventions.md`: its launch-argument table does not list `-uiTestSignedIn`, and lines ~171-174 and ~224-228 still describe the Save Password flake and the "run a primer first" advice. Update them.
- Brian's real-mode check: not needed (nothing user-visible changed).

## Effect on speed B
Its story S2e (the Save Password wait) is done by this package; the speed B agent skips it. The unconditional 3 s wait is gone from `LoginScreen.signIn`; the remaining waits to measure are the 20 s bounded wait for the sheet in the few real-form tests and the per-test waits, not the sign-in. Baseline numbers are in `Docs/process/ui-test-timing.md` (section "Sign-in time").

## PROGRAM.md section 9 line
ui-test-save-password-v1 done on feat/ui-test-save-password: Save Password sheet stopped in UI-test mode (`-uiTestSignedIn`; sign-in 11 s to 5 s warm), B-5/B-5b closed, named tests 20 of 20 first-on-clone, Full 137/1/2 (DSH10 B-7 open); speed B skips S2e.
