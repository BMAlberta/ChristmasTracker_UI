# ui-test-speed-a (package ui-test-speed-a-v1, solo mode)

Branch `feat/ui-test-speed-a`. Scripts and docs only; no Swift, plans, UI tests, contract or pbxproj touched.

## What changed
- S1 `scripts/ui-test.sh <plan> --only <Class>[/<test>] ...` (repeatable) passes `-only-testing:ChristmasTrackerUITests/<sel>`.
  Selection is recorded in the result file (`only:`) and the summary line. Malformed or valueless `--only` exits 2.
  A selection that matches nothing fails through the existing "no tests ran" path, with a clearer message.
  Real run: `scripts/ui-test.sh Smoke --only NoSuchClassUITests` printed "no tests matched selection
  (NoSuchClassUITests) or none ran", `overall: FAIL`, exit 1 (0 passed, 0 failed).
- S2 After each run: 10 slowest tests, totals by class, overhead (wall minus sum of durations; labelled when
  workers > 1). Parsed from `xcrun xcresulttool get test-results tests` (Test Case nodes, `nodeIdentifier`,
  `durationInSeconds`; schema inspected on a real bundle). Recorded in the result file as `timing:` lines.
- S3 `--workers N` / `CT_UI_WORKERS` (flag wins; non-positive-integer exits 2). N>1 uses
  `-parallel-testing-enabled YES -parallel-testing-worker-count N`. E2E forced to 1 worker with a note. One sim lock
  covers the whole run. Workers recorded in result file and summary. `DEFAULT_WORKERS=3`, set from measurement.
- S4 `AGENTS.md` tier table and rules added (wording below).
- `scripts/verify.sh` now runs `scripts/test-ui-test.sh` in the non-quick script tests.

### AGENTS.md wording (as committed)
```
## UI test tiers

| Tier | What runs | When |
|---|---|---|
| Story loop | Smoke plus `--only` affected classes | Every fix cycle |
| Story hand-back | Smoke plus the affected plan, once | End of each package |
| Category complete | Dashboard or Full plus the Screenshots plan (full matrix once speed B lands) | Once, when every package of the category is done |
| Pre-merge | Full | Brian |

Rules:
- Never run the whole Screenshots plan in a fix loop; one Screenshots run per category.
- A failing test is re-run alone with `--only` (`scripts/ui-test.sh <plan> --only <Class>/<test>`), not by repeating the plan.
- Run UI plans with `--workers` at the default, which is 3 (measured on an M4 Pro 48 GB; see `Docs/process/ui-test-timing.md`). `--workers 1` gives the old serial run. E2E always runs 1 worker.
```

## Files changed
`scripts/ui-test.sh`, `scripts/lib/ui-test-lib.sh` (new), `scripts/test-ui-test.sh` (new), `scripts/verify.sh`,
`AGENTS.md`, `Docs/process/ui-test-timing.md` (new), `Docs/reports/ui-test-speed-a.md` (new).

## Commits
`db8d028` S1-S3 code; `861ba7d` verify.sh; `2658fd3` default workers 3; `fb9f9c4` S4 AGENTS.md; docs commit last.

## Measurement (details in `Docs/process/ui-test-timing.md`)
| Dashboard workers | Wall | Pass / fail / skip | Failing set |
|---|---|---|---|
| 1 | 990s | 59 / 0 / 1 | none |
| 3 | 413s | 58 / 1 / 1 | archivedLink |
| 4 | 345s | 57 / 2 / 1 | archivedLink, DSH14 accessibility5 Dark |

Default chosen: 3 (under the 8 min target; 4 is only 17% faster and had an extra failure).
`--repeat 2` at 3 workers: 404s and 389s, both `fail/58/1/1`, same failing test (archivedLink) both times, so the
signatures are identical and the only difference from a clean run is the known failure. Full at 3 workers: 430s,
62 / 1 / 2, failing set archivedLink.

## Findings
- Class distribution: parallel distribution is per class. `--only DashboardDensityUITests` at 3 workers: 263s wall
  vs 216.8s of test time (no gain; 46s overhead). The 223s Density class caps the plan speedup. Not verified by
  per-worker logs.
- DSH11: `testDSH11_loading_skeletonThenContent` also fails when run alone with `--only` (serial, 52s): "No matches
  found ... dashboard.loading"; the element tree shows a system "Save Password?" sheet. It passed in the parallel Full run.
  Not changed.
- archivedLink `testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity()` fails at any worker count, alone
  and in plans: failed in all 5 parallel plan runs and the isolated run, passed once in the serial plan run.
  Counted as the known failure when comparing signatures. Not changed or retried.
- No cloned simulators remain after parallel runs (`xcrun simctl list devices`, and the XCTestDevices set is empty).

## Raw verify.sh and Smoke summary
```
=== test-release.sh: 92 passed, 0 failed ===
=== test-destination.sh: 17 passed, 0 failed ===
=== test-sim-lock.sh: 13 passed, 0 failed ===
=== test-ui-test.sh: 29 passed, 0 failed ===
=== verify: step timings ===
 228s  total
=== verify: OK ===   (exit 0)
```
Smoke (inside verify): `run 1: pass, 1 passed, 0 failed, 0 skipped, 51s, exit 0` /
`--- ui test plan Smoke: 1 run(s), 52s wall, workers 3, only (all) ---` / `--- overall: pass ---`.

## Deviations
- S1-S3 are one commit (all in one script), not one per story.
- Workers 1 and the first workers 3 run were on `db8d028`; the rest on `861ba7d` (differ only in verify.sh). The
  default change and docs came after measurement. The Smoke run in verify used the new default of 3.
- Sim lock code is unchanged: it was already one lock for the whole script, which covers the clones.

## Not done or partial
- No serial Full run; no Workers 2/5/6 runs.
- Class distribution not confirmed from per-worker logs, only from timing.
- The `ui-test-lib.sh` timing parser has only been run against real bundles of Dashboard/Full/Smoke plans.
- Screenshots plan not run (by instruction). PROGRAM.md not edited.
- The archivedLink and DSH11 failures remain unfixed.

## Open follow-ups
- Fix or triage archivedLink (consistently failing in parallel and alone) and DSH11 (the "Save Password?" sheet).
- Split `DashboardDensityUITests`; it is the floor for parallel wall time.
- Decide whether to try 4 workers once the DSH14 failure at 4 is understood.
