# POLISH1-2: icons and legend (A1, A2, A5)

Branch `feat/polish-dsh1-lst1`. Solo. No contract change.

## What changed

- A1: verified. `TabSelection.lists.title == "Lists"` is already pinned by `DashboardReview13Tests.firstTabTitle`, so no new test. Fixed the stale comment in `Navigation/TabBarView.swift` ("Dashboard Tab" became "Lists Tab (the dashboard screen)"). Grep found no other use of "Dashboard" as a tab name in app code or UI tests (`dashboard.*` identifiers left alone).
- A2: `DashboardLegendItem` (`Features/Dashboard/Components/DashboardCardView.swift`) now fills the Bought swatch with `MetricColor.bought` through a new `static let filledMetric`. The `hue` parameter is removed. Person hue stays on the avatar tile and budget bars. The legend only exists on the Detailed card; Compact and Rows (`DashboardDenseEntryView`) draw no legend, and their item bar is the shared `DashboardItemsBar` (bought colour). `MetricColor.color` is the dynamic pair, so dark mode follows.
- A5: `DashboardSentence.iconName` maps `.none` to `AppIcons.gift`. `ListDetailTone.iconName` splits `.none` (gift) from `.calm` (calm check). Doc comments updated.
- Tests: `DashboardReview13Tests` (legend metric equals bought and the item bar metric; source scan that the legend takes no hue), `HeaderSharedPartsTests.dashboardIcons`, `ListDetailToneMappingTests.sentenceIcons`, `DashboardSentenceTests` helper now expects gift for no tone.

Files: `Features/Dashboard/Components/DashboardCardView.swift`, `Features/Dashboard/ViewState/DashboardSentence.swift`, `Features/Lists/ViewState/ListDetailToneMapping.swift`, `Navigation/TabBarView.swift`, and under `ChristmasTrackerTests/`: `Features/Dashboard/DashboardReview13Tests.swift`, `Features/Dashboard/DashboardSentenceTests.swift`, `DesignSystem/HeaderSharedPartsTests.swift`, `Features/Lists/ListDetailToneMappingTests.swift`.

## Commands and raw output

Red (tests edited first, production untouched), `scripts/test.sh ChristmasTrackerTests/DashboardReview13Tests`:

```
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
WARNING: no tests ran
```

Red for the right reason: the test target does not compile because `DashboardLegendItem.filledMetric` does not exist yet. The icon tests were edited in the same pass and would have failed on the old `calm` mapping.

Green, `scripts/test.sh ChristmasTrackerTests` (all unit tests, after the change):

```
--- xcodebuild exit status: 0 ---
--- tests: 6699 passed, 0 failed, 0 skipped ---
```

`scripts/verify.sh` raw summary: see the end of this file.

UI tests: no UI test asserts the sentence icon or the legend swatch colour (grep of `ChristmasTrackerUITests` found none), so no UI test class was run for this story other than the smoke lane inside `verify.sh`.

## Deviations

- The dashboard-only `hue` parameter was removed from the private-then-internal `DashboardLegendItem`, and the struct went from `private` to internal so the test can read `filledMetric`. Within Gate 1 scope.
- Screenshot check: not performed (no booted simulator with the app running).

## Not done or partial

- No new A1 test was added because one already exists.
- No UI test for the legend colour or the gift icon (colour and icon are not queryable through accessibility).
- Dark mode legend colour is covered only by reasoning (shared `MetricColor.bought.color`), not by a pixel check.

## verify.sh summary

```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  12s  build
  16s  configuration check
 120s  unit tests
  83s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  14s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 259s  total
=== verify: OK ===
```

Unit tests inside verify: 6699 passed, 0 failed, 0 skipped. UI smoke lane passed (83s).
