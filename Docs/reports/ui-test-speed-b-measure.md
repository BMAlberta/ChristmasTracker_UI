# ui-test-speed-b measurement phase 2

Solo, branch feat/speed-pass-b, commit 0f33c0f (all runs). Uncommitted unrelated files (Package.resolved, Docs/design/*) untouched; the result files say
`dirty: true` because of them. No code edited. One UI run at a time.

## Commands and raw summaries

```
scripts/ui-test.sh Dashboard
  run 1: pass, 59 passed, 0 failed, 1 skipped, 325s, exit 0   (wall 326s, workers 3, sum of durations 670.4s)
  build/ui-test-results/0f33c0f93f-Dashboard-20261204-210817.txt
CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots
  run 1: pass, 47 passed, 0 failed, 0 skipped, 1247s, exit 0   (wall 1248s, sum 3352.2s)
  build/ui-test-results/0f33c0f93f-Screenshots-20261204-211356.txt
scripts/ui-test.sh Screenshots --repeat 2
  run 1: pass passed=44 failed=0 skipped=3 seconds=289 | run 2: pass passed=44 failed=0 skipped=3 seconds=288 | total 578s | differing_runs: none
  build/ui-test-results/0f33c0f93f-Screenshots-20261204-213454.txt
```

| Run | Wall | Target | Met |
|---|---|---|---|
| Dashboard | 325 s | 300 s | no (25 s over) |
| Screenshots full matrix | 1247 s | 1500 s | yes |
| Screenshots light only | 289 s / 288 s | 720 s | yes |

Failures: none in any run. Dashboard compare: 2026-12-02 413 s (archivedLink failing), bea38e8 375 s (DSH11, ERR1 failing); now no failures, archivedLink
passes. The Dashboard figure at af94ad6 was not re-measured (doc figure used).

Slowest 10 and class totals are in `Docs/process/ui-test-timing.md`, section "Speed B".

## Name diff

Export: `xcrun xcresulttool export attachments --path <bundle> --output-path <new empty dir>` into `/tmp/ct-speedb-names-full2` (full, bundle
`/tmp/ct-ui-results-Screenshots-1796436836-1.xcresult`), `-light` (repeat run 1, `...1796438094-1`) and `-light2` (repeat run 2, `...1796438384-2`). The
stdout of each export was redirected to `/tmp/ct-speedb-lists/*-export.txt`; names are the suggested names without the `_0_<UUID>.png` suffix
(scripts in `/tmp/ct-speedb-lists/`, outside the export dirs). An earlier first export of the full bundle (`/tmp/ct-speedb-names-full`) was kept only as a
stray; its output was not used because the tool-results file is under a blocked path.

- Full: 692 distinct names (692 PNGs). Light run 1: 115. Light run 2: 119.
- Light is NOT a strict subset: run 1 has `listDetailPurchase-errorBanner-light-02` which the full run lacks; run 2 has
  `listDetailSheets-actionsOwner-light-02` which the full run lacks. Cause: the shot count of the compare-loop packs (Purchase, Sheets; unchanged by
  S2a) varies between runs of the same mode (typedCost-light 5 or 7, overPurchaseNote-light 5 or 7, errorBanner-light 1 or 2, actionsMember-light 1 or 2,
  actionsOwner-light 1 or 2). By group (scenario x mode) and for shot 01 light is a subset. Not a package regression that I can show, but I have no
  pre-package run of those packs to prove it was already variable.
- Pre-package set at af94ad6: names are computed at run time, so I derived the groups from the code (`git show` / `git grep` at af94ad6): the dashboard
  pack `<fixture>-<light|dark|accessibility5>-<density>` for 4 fixtures (36) plus `dashOver-light-detailed-lower`; `fullError-<dashboard|children>-<3 modes>`;
  `listDetailBody-<17 scenarios>-<4 modes>-NN`; `listDetailGallery-<4 modes>-NN` and `-NN-toast`; `listDetailSheets-<9>`, `listDetailPurchase-<7>`,
  `listDetailStates-<4>` x 4 modes, `-NN`. Every one of these groups is present in the full-matrix set with contiguous numbering from 01. Per-group shot
  counts at af94ad6 were not available.
- Older bundle: no pre-package bundle with the whole packs existed. The `/tmp/ct-ui-results-Screenshots-*` bundles from Nov 30 to Dec 2 belong to result
  files of 316 to 647 bytes (one test or one class each); I did not open them, so the same-name image comparison was not done.

## Spot checks (full matrix, PNGs in /tmp/ct-speedb-names-full2)

1. `listDetailBody-stress-accessibility5-12` (last shot of the longest scenario): the end of the list: the last item ("Surprise Weekend Getaway ...",
   High, $640.00, Qty 3, Surprise tag, "1 of 3 bought") fully visible, the green buy floating button at the bottom right, empty space below. The scroll
   did reach the end; nothing cut off. Matches.
2. `dashOver-light-compact` (applied by `-uiTestDashboardDensity compact`): header, view switch with the middle (compact) button selected, two compact
   cards (Tommy D. near limit, Jordan Sample over by $30.00), top of the page. Matches.
3. `listDetailPurchase-typedCost-accessibility5-05` (Purchase pack, accessibility5, after the triage scroll): the Record purchase sheet with the
   keyboard up; "Quantity: 1" row, the Total cost field showing "$ 20" (typed value visible with the cursor; the "Total cost" label is clipped at the lower
   edge of the scrolled area), the Record purchase button fully visible and enabled, and Cancel below it. So the cost field and the Record button are
   both visible; the field's lower edge is clipped. The sheet's top is hidden behind the status area (scrolled). Opening state (before the scroll) was not
   imaged.

## Deviations

- The Dashboard target (5 min) was missed by 25 s; docs written anyway as instructed, no tuning.
- Light-only subset check failed by one name per run (see above).
- A background wait command was used repeatedly (an until-loop on the result file) because the harness blocks foreground sleeps; no run was started twice.

## Not done or partial

- Dashboard baseline at af94ad6: not re-measured.
- No same-name image comparison with a pre-package bundle (none existed).
- Per-group shot counts at af94ad6 not known; the name check is group-level.
- The accessibility5 buy sheet before the scroll was not imaged; the layout question stays open for a human.
- DSH10 and Reachability_dashboard flakiness under 3 workers not diagnosed (both passed in the Dashboard plan run).
- verify.sh not run (docs and measurement only).
