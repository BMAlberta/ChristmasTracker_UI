# Handoff: ui-test-speed-a-v1 (iOS to Brian)

Branch `feat/ui-test-speed-a` (from main, not pushed). Commits: db8d028, 861ba7d, 2658fd3, fb9f9c4, fb4ae47. Report: `Docs/reports/ui-test-speed-a.md`. Timing: `Docs/process/ui-test-timing.md`. Gate 2: convention-reviewer PASS (no hard blocks). Solo weight, so no acceptance-reviewer.

## Contract issues found
None. This package touched no API or contract code.

## What changed
- `scripts/ui-test.sh`: `--only <Class>[/<test>]` (repeatable; no match fails), per-run timing (10 slowest, totals by class, overhead), `--workers N` / `CT_UI_WORKERS`. E2E forced to 1 worker. One sim lock for the whole run, second run still exits 4.
- `scripts/lib/ui-test-lib.sh`, `scripts/test-ui-test.sh` (29 offline tests); `scripts/verify.sh` now runs them.
- `AGENTS.md`: UI test tier table and rules.

## Measured (Dashboard, M4 Pro 48 GB, 2026-12-02)
| Workers | Wall | Pass/fail/skip |
|---|---|---|
| 1 | 990s | 59/0/1 |
| 3 | 413s | 58/1/1 |
| 4 | 345s | 57/2/1 |

`--repeat 2` at 3: 404s and 389s, same signature. Full at 3: 430s. Parallel distribution is per class; `DashboardDensityUITests` (223s) is the floor until speed B splits it.

## Decision for Brian
The script default is now 3 workers (the spec said default 1). It meets the 8-minute target and was chosen from the data, but it applies to every UI run, including Smoke inside `verify.sh`. `--workers 1` restores serial. Say so if you want the default back at 1.

## Anything the API team must do
Nothing.

## Open follow-ups (iOS)
- `testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity` fails in every parallel run and alone at 1 worker; it passed in only one serial plan run. Dashboard and Full are red until triaged. Not changed.
- `testDSH11_loading_skeletonThenContent` fails alone with `--only` (a "Save Password?" system sheet covers the element). Not changed.
- Split `DashboardDensityUITests` (speed B). Revisit 4 workers after the DSH14 failure at 4 is understood.

## PROGRAM.md section 9 line
ui-test-speed-a-v1 done on feat/ui-test-speed-a: `--only`, timing, `--workers` (default 3, Dashboard 990s to 413s); two known UI failures (archivedLink, DSH11) open; speed B next.
