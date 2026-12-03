See CLAUDE.md for all agent, orchestrator, and pipeline instructions.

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
