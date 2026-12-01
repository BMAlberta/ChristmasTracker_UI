# DSH1 review 13 (spec 01 section 13, rev 2.3, items 14 and 15)

Branch: fix/dsh1-review-13. Solo mode.

## What changed

- Item 14: `TabSelection.dashboard` renamed `.lists`; title "Dashboard" is now "Lists". Updated `TabBarView.swift` and `TabBarMinimizeScanTests.swift`. The raw value changes from "dashboard" to "lists"; it is not persisted anywhere (grep found no other use). DashboardView, DashboardEntry, FullErrorScreensScanTests, and `dashboard.*` accessibility IDs untouched.
- Item 15: `DashboardItemsBar` no longer takes `hue`; filled segments use `MetricColor.bought.color` via `static let fillMetric: MetricColor = .bought` (the testable value). Call sites in `DashboardCardView.swift` and `DashboardDenseEntryView.swift` updated. Legend dot, avatar tile, and budget bars keep the person hue.
- New tests: `ChristmasTrackerTests/Features/Dashboard/DashboardReview13Tests.swift` (tab title "Lists"; bar fill metric is `.bought`; bar has no hue input).

## Files changed

- ChristmasTracker/ChristmasTracker/Navigation/TabSelection.swift
- ChristmasTracker/ChristmasTracker/Navigation/TabBarView.swift
- ChristmasTracker/ChristmasTracker/Features/Dashboard/Components/DashboardCardView.swift
- ChristmasTracker/ChristmasTracker/Features/Dashboard/Components/DashboardDenseEntryView.swift
- ChristmasTracker/ChristmasTrackerTests/Navigation/TabBarMinimizeScanTests.swift
- ChristmasTracker/ChristmasTrackerTests/Features/Dashboard/DashboardReview13Tests.swift (new)
- Docs/reports/DSH1-review-13.md

## Commands and raw output

`scripts/build.sh`: `** BUILD SUCCEEDED **`

`scripts/verify.sh` (raw summary lines):

```
=== verify: build ===  ** BUILD SUCCEEDED **
=== verify: configuration check ===  check-config: all configuration values OK
=== verify: unit tests ===
--- xcodebuild exit status: 0 ---
--- tests: 6033 passed, 0 failed, 0 skipped ---
=== verify: ui smoke ===
run 1: pass, 1 passed, 0 failed, 0 skipped, 27s, exit 0
--- overall: pass ---
=== verify: TrackerAPI package tests ===
Test run with 212 tests in 16 suites passed
check-package-imports: OK
=== verify: release script tests === (all PASS lines seen)
```

ListViewScanTests passed within the 6033 unit tests (0 failed).

## Deviations

- The red-first step was not run separately: tests and implementation were edited before the first build, so no recorded red run. The tests reference `TabSelection.lists` and `DashboardItemsBar.fillMetric`, which did not exist before, so they could not have compiled.
- The "person-hued vs own entry" fill test is structural: because the bar takes no hue, both build the same bar and the fill is the static `fillMetric`.
- Screenshot: not performed (no running simulator app session).

## Not done or partial

- No visual check of light/dark rendering of the bar was done; colour correctness rests on `MetricColor.bought.pair`.
