# ui-test-speed-b S2a to S2d

Solo mode, branch feat/speed-pass-b. One commit per story (S2a b53175f, S2b e29106e, S2c 150db77, S2d this report). No production behaviour change
(S2b adds a launch flag that is ignored in production). Attachment names unchanged.

## S2a: swipe loops stop on the last row (commit b53175f)

What changed: `ListDetailBodyScreenshotPackCase.capture` (the base of the 4 body pack classes) no longer compares two full-screen PNGs after
every swipe. After each swipe it reads `bottomMarker`: the LAST element in tree order whose identifier starts with `list.item.` or `list.empty`
(identifier plus top edge, and whether its frame intersects the screen). The page is at its end when that marker is unchanged after a swipe and on
screen; then the loop stops without taking another screenshot. A changed marker means the page moved, so the shot is attached with no PNG compare.
The old PNG compare is kept only as a fallback when there is no marker, or the marker is unchanged but off screen. The hard cap `maxSwipes` (14) stays.

Sentinel decision: no bottom sentinel identifier exists in the views (`listDetail.root` is the whole scroll view; the groups have only headers
`list.group.*`). A bare "last row is hittable" is NOT equivalent: the last row is hittable before the bottom padding is scrolled, and the old loop
took one more shot there. So the stop test is "the last row stopped moving", which is the same event the PNG compare detects. No production
identifier was added. The last element is the last row (or its `.buy` button, e.g. `list.item.x7.buy` in `stress`) or `list.empty.add` in the empty
scenarios; it needs no per-scenario table.

Verification (one run, both scenarios, with a TEMPORARY cross-check that was removed before the commit): for every swipe the loop also took the
old PNG compare and asserted that the two decisions (end or not end) agree. Run: `scripts/ui-test.sh Screenshots --only
ListDetailBodyScreenshotPackUITests/testScreenshotPack_stress --only ListDetailBodyScreenshotPackUITests/testScreenshotPack_emptyCanAdd --workers 1`
-> `2 passed, 0 failed`, no cross-check failure, 38 decisions logged, all agree. Shots per mode seen: emptyCanAdd light 1, dark 1, accessibility5 3,
accessibility5-dark 3; stress light 3, dark 3, accessibility5 12, accessibility5-dark 12 (the last decision in each mode is the end, not attached).
So the short (1 shot, no scroll) and the long (12 shots, 11 swipes at accessibility5) cases give the same shots as the PNG compare. The run took
170 s wall for the two tests with the 4 modes; I have no old-loop run of the same tests, so I claim no time saving figure.

Kept as is: `ListDetailScreenshotPackCase` (sheets, purchase, states packs). Its states are sheets over the screen, the loading skeleton and the
items-unavailable card: a swipe can move or expand a sheet while the rows behind do not move, so a row position cannot say whether the screen
changed. Its compare loop stays; a comment says why. Not touched: the component gallery pack (scrolls to its own `gallery.end` marker already).

## S2b: -uiTestDashboardDensity (commit e29106e)

- `UITestLaunchOptions`: new `dashboardDensity: DashboardViewMode?`, parsed from `-uiTestDashboardDensity detailed|compact|rows` like the other
  value flags (unknown or missing value goes to `rejectedArguments`; production returns `.none`); header flag list updated.
- `ChristmasTrackerApp.init`: after the reset block, `viewModeStore.set(density)` writes the density to the very store the dashboard reads and the
  view switch writes (`UserDefaultsDashboardViewModeStore`, key `dashboard.viewMode`). So the density the argument applies IS the saved setting, not a
  look-alike; `DashboardScreenModel` reads it in its init.
- Tests first: 5 new test functions in `UITestLaunchOptionsTests` (every value, nil by default, unknown value rejected, missing value rejected
  with the next flag still applied, production ignores). Red: `scripts/test.sh ChristmasTrackerTests/UITestLaunchOptionsTests` exit 65, 0 tests
  (compile error: no member `dashboardDensity`). Green after: `54 passed, 0 failed`.
- `UITestLaunch.arguments`/`launchApp` and `DashboardUITestCase.launchDashboard` take `dashboardDensity: String?`.
- `DashboardScreenshotPackCase.launch` is now one call to `launchDashboard(... dashboardDensity:)`; the viewSwitch scroll-and-tap and the
  seed-on-standard-then-relaunch path are removed (dashAllBought just launches with the argument). DSH-12 persistence tests untouched.
- `Docs/process/ui-test-conventions.md`: one row for the flag in the launch argument table.
- Run: `scripts/ui-test.sh Screenshots --only DashboardAllBoughtScreenshotPackUITests/testScreenshotPack_dashAllBought --workers 1` -> `1 passed`,
  65 s test; the 9 exported attachment names are `dashAllBought-<light|dark|accessibility5>-<detailed|compact|rows>` (unchanged). The test's own
  wait on `home.entry(id: "mock-list-child", in: density)` passed for all 9, which confirms the density was applied.

Deviation to note: the old path scrolled the page to the view switch before tapping it (`scrollUntilHittable`); at accessibility5 that may have
left compact and rows shots slightly scrolled. Now every shot is at the top of the page. I did not compare old and new images.

## S2c: screenshot matrix (commit 150db77)

- `ScreenshotMatrix.isFull` (in `UITestLaunch.swift`) reads `CT_SCREENSHOT_MATRIX == "full"`.
- Default light only; full adds dark, accessibility5, accessibility5-dark: body packs and the three real-screen packs (`modes`), the dashboard
  pack (`variants`: light x 3 densities, plus dark and accessibility5 x 3 with full; `dashOver-light-detailed-lower` stays always), the full-error
  pack (`variants`), and the component gallery pack (its three non-light tests `XCTSkipUnless` the full matrix). Light names are unchanged.
- `scripts/ui-test.sh` forwards `CT_SCREENSHOT_MATRIX` as `TEST_RUNNER_CT_SCREENSHOT_MATRIX` (and unsets a stale prefixed value when it is not set);
  the dry run and the result file show the matrix. `scripts/test-ui-test.sh`: 2 new cases (29 -> 31 passed).
- `AGENTS.md`: the tier row now says "light only by default; the category design review sets `CT_SCREENSHOT_MATRIX=full`", plus a rule line.
  `Docs/process/ui-test-conventions.md`: a paragraph about the matrix (the counts below it describe the full matrix).
- Run (the forwarding is the risky part, so the full path was the one run): `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only
  FullErrorScreenshotPackUITests/testScreenshotPack_fullError_dashboard --workers 1` -> 1 passed; attachments `fullError-dashboard-light`, `-dark`,
  `-accessibility5`. The default (light only) path was not run end to end; it is `Array(all.prefix(1))` / the light list.

## S2d: can appearance and Dynamic Type change on a running app? (investigation, nothing adopted)

Experiment (throwaway script outside the repo, holding the sim lock, base simulator, no erase): launch the Debug app with `xcrun simctl launch`
(mock, signed in, fixture standard) and change `xcrun simctl ui <udid> appearance|content_size` while it runs, then `simctl io screenshot`.

Raw results (shot, first 12 hex of sha1; the status bar clock and the tab bar glass make some hashes differ on their own, so I looked at the images):

```
A1-light-large                         b6035d3da2c5   no override, system light
A2-after-system-dark                   ea983c5c4c96   same running app after system dark   (image: fully dark theme)
A3-after-system-a5                     9decb7331b24   after system content size a5
D1-override-light                      b6035d3da2c5   -uiTestAppearance light, system light
D2-override-light-system-dark          321351d23f9e   same running app after system dark   (image: still light, looks the same as D1)
B1-override-dark-a5 484ab3849682 / C1-override-dark-a5-system-dark-xs 23d38fc64bd6   (C1 not inspected)
terminate+launch call (simctl, returns before the app is ready): 0.22 s, 0.55 s, 0.52 s
```

Findings:
1. Without in-app overrides a running app follows `simctl ui appearance` (A2 is dark) and content size changes live.
2. The app applies `-uiTestAppearance` as `.preferredColorScheme` and `-uiTestDynamicType` as `.dynamicTypeSize` on the root view
   (`UITestVisualOptions.swift`). Those win over the system: D2 stayed light with the system dark. So with the current launch arguments a
   system-level change would NOT affect the capture. A mode switch without relaunch would need a launch with no override arguments (as the
   `systemContentSize` path of the list detail classes does), and the capture would then rely on system settings instead.
3. The XCUITest runner runs on the simulator and has no shell, so `simctl` cannot be called from inside a test. `XCUIDevice.shared.appearance`
   exists for appearance; there is no XCUITest API for content size (only driving the Settings app, slow and flaky). So changing the mode inside one
   test is only possible for appearance, not Dynamic Type.
4. Relaunch cost (Docs/process/ui-test-timing.md, UIT-SP-3): a signed-in launch to the dashboard shown is about 5.4 s warm, 6.2 s cold. The
   `simctl launch` figures above exclude the wait for the screen and are not comparable. A scenario has at most 3 relaunches saved (about 16 s)
   and S2c already removes 3 of the 4 launches per scenario by default.

Recommendation: do not adopt. It would save at most about 5 s per extra mode, only for appearance, only in the full-matrix runs, and it would
change how the capture is made (system vs in-app override), with no proof the images are identical (the in-app override also differs from the
system setting for presented sheets, see the harness notes in ui-test-conventions.md). Keep the relaunch per mode.

## Commands and raw output

`scripts/build.sh`: `** BUILD SUCCEEDED **` before each commit.

verify.sh summary of S2a (unit test file with the red S2b tests stashed for it), S2b and S2c, each ended `=== verify: OK ===`:

S2c (last):
```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   1s  derived spec
   8s  build
  16s  configuration check
 116s  unit tests
  76s  ui smoke
   5s  TrackerAPI package tests
   1s  import audit
  13s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 244s  total
=== verify: OK ===
```
S2b: 223 s total, unit tests 115 s, ui smoke 59 s, 29 script cases. S2a: 243 s total, unit tests 136 s, ui smoke 58 s, 29 script cases.
The S2d commit only adds this report; verify.sh was not re-run for it (docs only, after the S2c run).

## Deviations

- S2a: stop test is "last row stopped moving", not "last row hittable" (reason above). `ListDetailScreenshotPackCase` kept on the PNG compare.
- S2b: also edited `Docs/process/ui-test-conventions.md` (flag row); the density is written to the store at launch rather than overriding the
  read (same effect, and the setting stays the real one).
- S2c: also edited `ui-test-conventions.md`; `scripts/ui-test.sh` prints/records the matrix.
- The red S2b tests had to be stashed while S2a ran its UI scenario and verify (the unit test target would not compile).

## Not done or partial

- The Screenshots plan was not run (by instruction); no end-to-end run of any full pack. One scenario run per story only.
- S2a: no timing comparison old vs new; the run was 2 scenarios in the first class only. Equivalence is shown by the 38-decision cross-check on those
  two scenarios, not by running all 17 scenarios or the gallery (lazy grid) scenarios `shopperGallery`/`stressGallery`. The marker logic for a lazy
  grid (last materialized card) relies on the identifier plus position changing while scrolling; not run.
- S2b: old vs new dashboard shot images not compared (see the scroll deviation). Only `dashAllBought` was run.
- S2c: default (light only) path not run end to end; component gallery skip path not run; `CT_SCREENSHOT_MATRIX` unset means light only.
- S2d: C1 (override plus system change on content size) not inspected; content size override vs system was not separately proven visually.
  Nothing adopted.
- Docs/process/ui-test-timing.md and the class descriptions in ui-test-conventions.md still describe pre-S1 names (as noted in the S1 report).
