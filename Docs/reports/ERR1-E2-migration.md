# ERR1-E2 migration (complete, all gates green)

Branch `feat/err1-full-error-state`. Nothing committed. I did not edit tests; the Orchestrator fixed three stale assertions after my first run (see below).

## What changed per screen

| Screen | Change | Noun |
|---|---|---|
| Dashboard | `DashboardView.errorBody` renders `FullErrorStateView` (message identifier `dashboard.error`, Retry calls `model.refresh()`). `DashboardLoadState.fullErrorState(message:)` now returns `FullErrorState`. | your lists |
| List detail | full-error branch of `content` renders `FullErrorStateView(state: FullErrorState(what:banner:))`, retry unchanged | this list |
| Create list | children-load failure renders `FullErrorStateView`; the Dismiss action is gone (the full error is not dismissible); retry unchanged | your children |
| Item detail | `.error` and `.notLoaded` both render `FullErrorStateView`; `fullErrorContent` helper removed; `notLoaded` uses `(what:message:)` | this item |
| Children | `loadBanners` full-error row is a `FullErrorStateView` list row; stale banners still `InlineErrorBanner` | your children |
| Stats | new `StatsScreenModel.fullErrorState`; `failureBanner` kept only for the `banners.first` fallback and is nil on a full error; `StatsView` renders `fullErrorState` else `failureBanner` | your stats |
| Purchase history | `PurchaseHistoryModel.failureBanner` replaced by `fullErrorState`; `PurchaseHistoryFailureBanners.fullError(for:)` returns `FullErrorState?`; view renders it | your purchases |
| Budget editor | picker `.failed(reason)` renders `FullErrorStateView(what: "your budgets", message: reason)`; the "You can still save a budget with just a total." line stays | your budgets |

Retry identifiers: `FullErrorStateView` takes optional identifiers. Only Dashboard passes one (`dashboard.error` on the message element, which matches the new page object `fullError`). The Retry button is found by title "Retry" (`fullErrorRetry`). No other screen's old banner had an identifier that a UI test uses.

## Files

Edited (production): `App/UITestSupport/MockFixture.swift` (new case `dashFullError`, rawValue `dashFullError`, `fetchListsScript: [false, true]`, budget seed nil), `App/UITestSupport/MockDashboardData.swift` (new case added to the no-data switch arm; needed for exhaustiveness), `Features/Budgets/Views/BudgetEditorView.swift`, `Features/Children/Views/ChildrenView.swift`, `Features/Dashboard/ViewState/DashboardLoadState.swift`, `Features/Dashboard/Views/DashboardView.swift`, `Features/Items/Views/ItemDetailView.swift`, `Features/Lists/Views/CreateListView.swift`, `Features/Lists/Views/ListDetailView.swift`, `Features/PurchaseHistory/ViewState/PurchaseHistoryFailureBanners.swift`, `Features/PurchaseHistory/ViewState/PurchaseHistoryModel.swift`, `Features/PurchaseHistory/Views/PurchaseHistoryView.swift`, `Features/Statistics/ViewState/StatsScreenModel.swift`, `Features/Statistics/Views/StatsView.swift` (all under `ChristmasTracker/ChristmasTracker/`).

Deleted: `ChristmasTracker/ChristmasTracker/DesignSystem/Components/ErrorStateView.swift` (done with `git rm`, so the deletion is staged; nothing else is staged).

Edited (plan): `ChristmasTracker/Dashboard.xctestplan` now lists `DashboardFullErrorUITests` after `DashboardStateUITests`. `Full.xctestplan` uses `skippedTests` (only the screenshot pack), so it picks the class up with no edit. Smoke lists one class; E2E, Screenshots, Unit not touched.

Created: this report. The test-writer's files are as in `ERR1-E2-red-tests.md`.

## Commands and raw output

### Final runs (after the Orchestrator fixed the three assertions)

`scripts/test.sh`:
```
--- xcodebuild exit status: 0 ---
--- tests: 6027 passed, 0 failed, 0 skipped ---
```

`scripts/ui-test.sh Dashboard`, run A (before the fix, same production code) and run B (flake check, after):
```
run A: pass, 57 passed, 0 failed, 1 skipped, 848s, exit 0
run B: pass, 57 passed, 0 failed, 1 skipped, 847s, exit 0
```

`scripts/ui-test.sh Full`:
```
run 1: pass, 61 passed, 0 failed, 2 skipped, 911s, exit 0
--- overall: pass ---
```

`scripts/verify.sh` summary:
```
--- tests: 6027 passed, 0 failed, 0 skipped ---
run 1: pass, 1 passed, 0 failed, 0 skipped, 25s, exit 0   (Smoke)
check-package-imports: OK
=== test-release.sh: 92 passed, 0 failed ===
=== test-destination.sh: 17 passed, 0 failed ===
=== test-sim-lock.sh: 13 passed, 0 failed ===
   0s derived spec / 11s build / 14s configuration check / 96s unit tests / 25s ui smoke / 6s TrackerAPI package tests
   0s import audit / 18s release script tests / 0s destination script tests / 9s simulator lock script tests
 179s  total
=== verify: OK ===
```
(Build ended `** BUILD SUCCEEDED **`; TrackerAPI package run: 212 tests in 16 suites passed.)

### First unit run (before the fix)

`scripts/test.sh` (full unit run):
```
--- xcodebuild exit status: 65 ---
--- tests: 6024 passed, 3 failed, 0 skipped ---
FAIL DashboardFixtureLaunchTests/caseCount(): Expectation failed: MockFixture.allCases.count == 18
MockFixture.allCases.count → 19
FAIL MockFixtureTests/caseCount(): Expectation failed: MockFixture.allCases.count == 18
MockFixture.allCases.count → 19
FAIL UX1aErrorScanTests/screensUseInlineErrorBanner(): Expectation failed: source.code.contains("InlineErrorBanner(")
  (source.code is ListDetailView.swift)
```

`scripts/ui-test.sh Dashboard` (run 1):
```
run 1: pass, 57 passed, 0 failed, 1 skipped, 848s, exit 0, bundle /tmp/ct-ui-results-Dashboard-1796137999-1.xcresult
--- overall: pass ---
```
57 passed and 1 skipped: the new class adds one passed test to the earlier 56 passed, 1 skipped. `DashboardFullErrorUITests` passes.

## The three failing assertions of the first run (stale; the Orchestrator fixed them, I did not edit tests)

1. `MockFixtureTests/caseCount()` (`MockFixtureTests.swift` lines 47-48) and `DashboardFixtureLaunchTests/caseCount()` (lines 52-53) assert `allCases.count == 18` and a Set of raw values of 18. The brief requires the new `dashFullError` case, so the count is 19. The test-writer did not update them. Fix: change 18 to 19 in both files (four expressions).
2. `UX1aErrorScanTests/screensUseInlineErrorBanner` (rule 6, line 356) requires `ListDetailView.swift` to contain `InlineErrorBanner(`. ListDetailView only built it for the full error; its stale and action banners are drawn in `ListDetailBannersView.swift`. After migrating, the literal is gone from that file. Fix options for the Orchestrator: remove `ListDetailView.swift` from the rule 6 list (or add `ListDetailBannersView.swift`). I did not add a fake literal to production code.

## Not done or partial

- Nothing from the brief is left undone. Every command above passed on the final tree. Dashboard run A ran before the test fixes and run B after; production code was identical, so the two runs are a valid flake check (no flake seen).
- Visual check not performed: no screenshot taken (E3 owns it).
- The scan tests (`FullErrorScreensScanTests`, rule 7, rule 4, typography/button/surface scans, `errorStateViewIsDeleted`) pass.
- The paging literal "Couldn't load more. Try again." in `PurchaseHistoryView` was not flagged by rule 7.
- Not verified visually (no screenshot taken; E3 owns that). Stats and Children/Create list place the full-error view inside a ScrollView, List row or card, where its `maxHeight: .infinity` may not centre the way it does on the Dashboard. Check in E3.
- Create list lost the Dismiss action on the children failure (full error is not dismissible); `dismissedLoads` is still used elsewhere in that view.
- No @Instrumented changes were needed (no new async/throws functions).
