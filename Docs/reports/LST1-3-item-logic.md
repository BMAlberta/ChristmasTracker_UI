# LST1-3: item logic (groups, sort, pills, priority, counts)

Branch `feat/lst1-list-detail`. Solo path: one implementer wrote the tests, implemented and looped build and test; convention-reviewer passed (no hard blocks); its coverage gaps were closed with test additions. Interface: `Docs/reports/LST1-3-gate1.md`. Decisions D4 and D8 of `Docs/reports/LST1-gate1.md`. Contract CONFORMANT, revision 51. No API models or networking.

## What changed

- New `Features/Lists/ViewState/ListDetailItems.swift` (about 198 lines): `ListItemPriority` (1-3 High, 4-6 Medium, 7-10 Low; out-of-range clamped), `ListItemPill`, `ListDetailItemRow`, `ListDetailGroupKind`, `ListDetailGroup`, `ListDetailItemCounts`, `ListDetailItems`. Pure, nonisolated, Sendable, Equatable; reuses `ListDetailActions` and `ItemPermissions.visibleItems`; no `myRole`.
- Sighted callers: groups STILL TO BUY (available, partial), BOUGHT (purchased, wrapped, gifted), SURPRISES (every visible off-list item), pills, counts including surprises (D4). Blind kinds: one flat group, no pills, no counts, item status never read.
- Sort: raw api priority ascending, then case-insensitive name, then id.
- New `ChristmasTrackerTests/Features/Lists/ListDetailItemsTests.swift` (29 tests).

## Commands and raw output

Red run (implementer, `scripts/test.sh` on the new suite before the types existed): exit 65, `tests: 0 passed, 0 failed, 0 skipped`, "WARNING: no tests ran". The script printed no compiler text, so the missing-type cause is inferred from the failed build, not shown. A second run failed on a fixture argument order in the test file (fixed in the test). Third run green.

Green after the coverage additions, `scripts/test.sh` (run by the orchestrator):

```
--- xcodebuild exit status: 0 ---
--- tests: 6131 passed, 0 failed, 0 skipped ---
```

`scripts/verify.sh` (implementer's pasted summary, run after the 9 added tests):

```
   0s  derived spec
  10s  build
  13s  configuration check
  99s  unit tests
  25s  ui smoke
   5s  TrackerAPI package tests
   0s  import audit
  17s  release script tests
   0s  destination script tests
   9s  simulator lock script tests
 178s  total
=== verify: OK ===
```

## Deviations

- Sorting uses the raw priority value, not the clamped High/Medium/Low bucket, so priority 2 sorts above 3 although both read "High".
- Partial items count as open. `topOpen` can be an open surprise (D4: totals include surprises).
- Blind rows hard-code `showsBuy: false` rather than reading it from `ListDetailActions` (same result by rule 2).
- The reviewer's Gate 2 coverage gaps (open surprise in `open`, nil and zero `boughtByYou`, in-bucket sort, partial surprise pills, blind kinds with off-list items, `showsBuy` per status) were closed with 9 added tests; no production change.

## Not done or partial

- The red run did not show the missing-type compile error (see above).
- Sort order inside every group is asserted for open, bought, surprises and flat; sorting across different blind kinds is covered once.
- The blind-kind tests build capabilities with `caps(...)`, not the named blind-owner and blind-co-owner persona fixtures.
- Nothing is wired to a view yet (LST1-4 and LST1-6 consume these types). No simulator or screenshot check; no UI in this story.
- Acceptance-reviewer not run (solo path, per CLAUDE.md).
