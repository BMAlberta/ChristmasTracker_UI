# DSH1-S3: fixtures, launch options and dashboard UI tests (red until S4/S5)

## What changed (implementer step)
- `App/UITestSupport/MockFixture.swift`: 14 new cases (raw value = case name), `slowLoadDelay = 4`, per-fixture list repository, budget seed. `emptyLists` is now zero spend, no budget.
- `App/UITestSupport/MockDashboardData.swift` (new): the list sets of the dashboard fixtures, years from the app clock (active = current year, archived = year before).
- `Features/Lists/Repositories/MockListRepository.swift`: optional `seed:` (custom list set), `delay:`, `fetchListsScript:` (`[ok, fail, ok]`, a new repository restarts the script, later calls answer). Several `MockListData` statics went from `private` to internal so the fixture data can reuse them.
- `Features/Budgets/Repositories/MockBudgetStore.swift`: richer `Seed` (items per person, `hasBudget`), new seeds `fresh`, `near`, `over`, `overTotal`, `empty`. People with no spend and no purchases get no spend row.
- `ChristmasTrackerApp.makeMock` needed no change: it already feeds list, item, budget and stats from the fixture and the clock-derived `currentYear`.
- The test-writer's tests and UI tests are untouched.

## Fixture contract as implemented
| Fixture | Lists | Stats (Tommy / Jordan / Pat, total of budget) |
|---|---|---|
| standard | child 12/8, self, member 5/2 | 150.50 / 79.99 / 25, budget 1000 (600, 300) |
| emptyLists | none | zero, no budget |
| dashFresh | standard lists, nothing bought | zero spend, budget 1000 (600, 300) |
| dashNear | standard | 560 / 100 / 250 = 910 of 1000 |
| dashOver | standard | 560 / 330 / 270 = 1160 of 1000 |
| dashOverTotal | standard | 120 of 120 / 79.99 of 80 / 25 = 224.99 of 200 |
| dashAllBought | child 12/12, self, member 5/5 | standard |
| dashSolo | own list, 0 members | zero, no budget |
| dashSoloShared | own list, 3 members | zero, no budget |
| dashViewerOnly | viewer list, co-owner list | zero, no budget |
| dashArchivedOnly | two archived lists (year-1) | zero, no budget |
| dashOlderYear | standard + second Jordan list (year-1) | dashOver |
| dashDuplicates | standard + second Tommy list (year-1) | standard |
| dashStale | standard, fetchLists script [ok, fail, ok] | standard |
| dashSlowLoad | standard, repository delay 4 s (`slowLoadDelay`) | standard |
| dashStress | tommy, jordan (shopping), Pat done 6/6, own, viewer, co-owner, 1 archived | dashOver |

All other fixtures keep the 0.5 s delay.

## DSH-10 call count
- Old `DashboardView.task` (DashboardView.swift:58-63) calls `listService.loadLists(reason: .appear)` only when `listService.lists.isEmpty`. `ListService.loadLists` (ListService.swift:170-250): with an empty cache it makes exactly one `repository.fetchLists()` (line 250); a concurrent `loadLists` waits on the in-flight load instead of fetching (lines 181-198). Pull to refresh is `refreshLists(reason: .pull)` (DashboardView.swift:51-54) which fetches once (line 313). So launch = 1 call, pull = the next call; `[ok, fail, ok]` lines up with the old screen.
- Risks for S4 to guard: (1) with a non-empty, stale (>15 min) cache `loadLists` goes to `performRefreshLists` (one fetch); with a non-empty fresh cache it makes zero fetches. (2) `refreshLists` does not check `isLoadingLists`, so a refresh started while the launch load is in flight is a second fetch (`performRefreshLists` only checks `isRefreshing`, line 302). (3) The DashboardView `.task` re-runs on re-appear if the first load failed and lists are still empty. (4) `BudgetEditorModel` (lines 146, 226) also calls `loadLists`/`refreshLists`, but not at launch. The S4 screen model must make exactly one launch call. ListService was not changed.

## Existing tests
- grep for `emptyLists` and `MockFixture.allCases` users: only `MockFixtureTests` (edited by the test-writer), `MockFixtureCurrentYearTests` (lists only), `UITestLaunchOptionsTests` (parameterized over `allCases`). None broke; full unit run is green.

## Commands and raw output
- `scripts/build.sh`: `** BUILD SUCCEEDED **`
- `scripts/test.sh`: `--- tests: 5942 passed, 0 failed, 0 skipped ---` (5,911 baseline + 31 new)
- `scripts/ui-test.sh Smoke`: `run 1: pass, 1 passed, 0 failed, 0 skipped` / `overall: pass`
- `scripts/ui-test.sh Dashboard`: `run 1: fail passed=0 failed=32 skipped=1 seconds=1180 exit=65` / `overall: fail` (red as expected). Failure messages: 28 tests `XCTAssertTrue failed - The dashboard sentence did not appear after signing in`, 3 tests `The dashboard did not load after signing in`. Sampled two tests (`DashboardHeaderUITests/testDSH3_near_warnChipCellAndTag`, `DashboardHeaderUITests/testDSH2_fresh_nothingBoughtShowsRule5AndBoughtZero`): both fail waiting for the new `dashboard.sentence` identifier, which the old screen does not have (S4/S5).
- `scripts/verify.sh`: `=== verify: OK ===`, steps: build 10s, unit tests 93s, ui smoke 24s, total 165s; unit line from `scripts/test.sh` run separately: 5942 passed.

## Deviations
- Several `MockListData` statics (`otherOwner`, `child`, `otherPerson`, `created`, `updated`, `viewerMemberCapabilities`, `blindCoOwnerCapabilities`, `archivedOwnerCapabilities`) widened from `private` to internal (edit made with `sed`, not the Edit tool).
- The item mock keeps the default seed for every dashboard fixture; the extra fixture list ids (`mock-list-done`, older-year lists) fall back to owner capabilities in the item repository. Not exercised by the dashboard.

## Not done or partial
- The Dashboard UI plan is red by design until S4/S5; `Full.xctestplan` skip block left in place.
- The old `DashboardView` was not touched, so none of the new identifiers exist yet.
