# Handoff: iOS to Brian, 2026-12-04, package ui-test-speed-b

## Contract issues found

None.

## What changed

- S1: the big UI classes were split (Dashboard Density x3, Header x2, Sections x2, body packs x4, dashboard packs x4); no test body or attachment name changed.
- S2a: body screenshot loops stop when the last row stops moving instead of comparing full PNGs.
- S2b: new launch flag `-uiTestDashboardDensity` (ignored in production) so dashboard packs launch in the density directly.
- S2c: screenshot packs run light only unless `CT_SCREENSHOT_MATRIX=full`.
- S2d: investigation only, nothing adopted (app overrides win over `simctl ui`; relaunch costs about 5.4 s warm).
- Triage: Purchase pack scrolls the cost field clear of the bar at accessibility5 (test code); DSH11 and ERR1 launch signed in.
- Measurements (commit 0f33c0f, 3 workers): Dashboard 325 s (target 300 s, missed by 25 s; no failures), Screenshots full matrix 1247 s (target 1500 s), light only
  289 s and 288 s (target 720 s). Details in `Docs/process/ui-test-timing.md` and `Docs/reports/ui-test-speed-b-measure.md`.

## Anything the API team must do

Nothing.

## Deviations (for Brian)

- The package constraint says regression tests are not edited. The triage edited two regression tests, `DashboardStateUITests` (testDSH11) and
  `DashboardFullErrorUITests` (testERR1), to launch signed in instead of through the form. Reason: they failed 3 of 3 at af94ad6 under 3 workers (a race with
  the Save Password sheet) and passed 3 of 3 after. Brian accepted these edits on 2026-12-04.
- Dashboard target missed by 25 s; light-only attachment names are not a strict subset of the full matrix by one numbered shot per run (Purchase and Sheets
  compare-loop packs vary in shot count between runs).
- Open: DSH10 and Reachability_dashboard flake under 3 workers; ERR1 cause unproven; the accessibility5 Record sheet opens with the cost field under the bar
  (product decision).

## PROGRAM.md section 9 line

ui-test-speed-b: UI suite split and light-only screenshots by default; Dashboard 325 s (target 300 s, missed), Screenshots 289 s light and 1247 s full matrix, targets met; two regression tests edited to launch signed in, accepted by Brian.
