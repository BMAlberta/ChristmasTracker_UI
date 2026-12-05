# ui-test-speed-b S1: split the big UI test classes

Solo mode, branch feat/speed-pass-b. Test-only change: no test body, assertion, method name or attachment name changed.

## What changed

New files are in the synchronized folder `ChristmasTracker/ChristmasTrackerUITests/` (no .pbxproj edit). Tests moved whole.

| Class | Tests (file) |
|---|---|
| ListDetailBodyScreenshotPackUITests | stress, shopperCompact, nearLimit, emptyCanAdd |
| ListDetailBody2ScreenshotPackUITests | stressGallery, overBudget, allBought, emptyRecipient |
| ListDetailBody3ScreenshotPackUITests | shopper, coOwner, member, emptyCannotAdd, blindCoOwner |
| ListDetailBody4ScreenshotPackUITests | shopperGallery, recipient, viewer, archived |
| (base) ListDetailBodyScreenshotPackCase | Mode, modes, maxSwipes, setUp, attach, capture |
| DashboardScreenshotPackUITests | dashFresh |
| DashboardNearScreenshotPackUITests | dashNear |
| DashboardOverScreenshotPackUITests | dashOver (plus the -lower shot) |
| DashboardAllBoughtScreenshotPackUITests | dashAllBought |
| (base) DashboardScreenshotPackCase | Variant, variants, launch, capture, captureLowerHalf |
| DashboardDensityUITests | switch_threeIconButtons..., switch_exactlyOneSelectedAtATime, persistence_compactSurvives... (about 84 s) |
| DashboardDensityEntriesUITests | everyEntryIsOneElement..., ownAndFollowingEntriesNeverCarryCounts..., viewerAndCoOwnerKeepTheirTagWords..., archivedLinkKeepsItsCount... (about 80 s) |
| DashboardDensitySizesUITests | limitTagsOfShoppingEntries..., compactIsSmallerThanDetailed..., rows_consecutiveRowsOfOneSectionShareOneCard (about 59 s) |
| (base) DashboardDensityCase | the id lists (shopping, done, own, following, everyID, numberFreeIDs); Snapshot stays in the Entries class |
| DashboardHeaderUITests | DSH-1 to DSH-4b (7 tests) |
| DashboardHeaderPillUITests | DSH-5, DSH-18 x4, DSH-9 (6 tests) |
| DashboardSectionsUITests | DSH-6, 7, 8 x2, 13 (5 tests) |
| DashboardSections2UITests | DSH-15, 16, 19, 17, 20, 21 (6 tests) |

The Screenshots balance of the body pack is by a rough cost weight (heavy 4-5, medium 2, empty 1), about 10 each. Density estimates use the timing doc
durations; the unnamed tests were taken as about 18 s each (223 s total minus the five named ones).

Plans: `Screenshots.xctestplan` selectedTests and `Full.xctestplan` skippedTests gained the 3 body classes and the 3 dashboard pack classes;
`Dashboard.xctestplan` gained DashboardHeaderPillUITests, DashboardSections2UITests, DashboardDensityEntriesUITests, DashboardDensitySizesUITests.
Full selects the rest automatically, so it runs the same tests. Smoke and E2E reference none of these classes.

The unit scan `ListDetailViewsSourceScanTests/everyPackIsPinnedToTheScreenshotsPlan` requires every `*ScreenshotPackUITests.swift` file to be in
Screenshots and Full and in no other plan; the new pack classes follow that name rule and the base-class files do not end in it.

## Commands and raw output

Class vs plan check (grep, D=Dashboard S=Screenshots F=Full count), excerpt: every `*ScreenshotPackUITests` class: D=0 S=1 F=1; every new Dashboard class: D=1 S=0 F=0.

`scripts/build.sh` ended with `** BUILD SUCCEEDED **`.

`scripts/verify.sh` summary:

```
=== test-ui-test.sh: 29 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   1s  derived spec
   8s  build
  14s  configuration check
 156s  unit tests
  59s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  12s  release script tests
   1s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 265s  total
=== verify: OK ===
```

The new files are in the Xcode build manifest of /tmp/ct-derived (picked up by the synchronized folder).

## Deviations

- Class names for the new parts are numbered/suffixed (Body2..4, Sections2) instead of descriptive, to keep the `ScreenshotPackUITests` suffix and keep the originals' names.
- Base classes widen `private` members of the original classes to internal (needed for sharing); no behavior change.

## Not done or partial

- The split classes were NOT run (no UI plan run beyond Smoke in verify.sh; the Screenshots plan must not be run). The per-class cost balance is an estimate from the timing doc, not a measurement; the Header, Sections and body-pack splits were balanced by count/weight only.
- Candidates not split: DashboardAccessibilityUITests (90 s, 4 tests of about 30 s, uses private helpers; at the threshold); the ListDetail* regression classes
  (no per-class timings in the timing doc, so no basis to choose; ListDetailStatesUITests, ListDetailSheetsUITests, ListDetailPurchaseUITests are likely candidates once timed);
  ArchivedListsUITests (80 s) and DashboardStateUITests (78 s, one 46 s test) are under 90 s.
- Header (about 83 s each) and Sections (about 70 s each) halves are estimates.
- ui-test-timing.md and ui-test-conventions.md still describe the old class names; not updated (out of scope list).
