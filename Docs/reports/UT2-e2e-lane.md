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
