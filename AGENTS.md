See CLAUDE.md for all agent, orchestrator, and pipeline instructions.

## UI test tiers

| Tier | What runs | When |
|---|---|---|
| Story loop | Smoke plus `--only` affected classes | Every fix cycle |
| Story hand-back | Smoke plus the affected plan, once | End of each package |
| Category complete | Dashboard or Full plus the Screenshots plan (light only by default; the category design review sets `CT_SCREENSHOT_MATRIX=full`) | Once, when every package of the category is done |
| Pre-merge | Full | Brian |

Rules:
- Never run the whole Screenshots plan in a fix loop; one Screenshots run per category.
- A failing test is re-run alone with `--only` (`scripts/ui-test.sh <plan> --only <Class>/<test>`), not by repeating the plan.
- Run UI plans with `--workers` at the default, which is 3 (measured on an M4 Pro 48 GB; see `Docs/process/ui-test-timing.md`). `--workers 1` gives the old serial run. E2E always runs 1 worker.
- Screenshots matrix: the packs run light only by default. `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots` adds dark, accessibility5 and accessibility5-dark (the script forwards it to the tests as `TEST_RUNNER_CT_SCREENSHOT_MATRIX`). Attachment names of the light shots do not change.
