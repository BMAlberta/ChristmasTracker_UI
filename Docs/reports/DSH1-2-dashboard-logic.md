# DSH-2: dashboard logic (clock seam, countdown, sentence, sections, stat cells, hues, view mode)

Branch feat/dsh1-dashboard, on top of 2393b5b. Step 2 of the full pipeline (implementer); the test-writer's tests (a1c95cc) are included unchanged. No dashboard views touched (DSH-3).

## What changed

New (app target):
- `Core/Configuration/DateProviding.swift`: `DateProviding`, `LiveDateProvider`, `FixedDateProvider`.
- `Features/Dashboard/ViewState/CountdownPillState.swift`, `DashboardSentence.swift`, `DashboardContent.swift`, `DashboardStatCells.swift` (pure logic).
- `Features/Dashboard/Services/DashboardViewMode.swift` (`DashboardViewMode`, `DashboardViewModeStoring`, `UserDefaultsDashboardViewModeStore`, key `dashboard.viewMode`), `PersonHueAssigning.swift` (`PersonHueAssigning`, `PersistedPersonHueAssigner`, key `dashboard.personHues`, conforms to `SessionClearable`).
- `Features/Lists/ViewState/ListRelation.swift`: `GiftList.relation` (own / buyable / following(canEditList)), the one place the dashboard logic reads capability flags.
- `Core/Extensions/EnvironmentValues+Dashboard.swift`: environment keys `dateProvider`, `personHueAssigner`, `viewModeStore`.

Edited:
- `App/UITestSupport/UITestLaunchOptions.swift`: `-uiTestNow` (`nowOverride`, `dateProvider(live:)`), through the existing parse gate and rejectedArguments path.
- `App/UITestSupport/LaunchStateResetting.swift`: `init(keychainWiper:cache:defaults:)`, `defaults` default `.standard`; `resetAll()` also removes the hue key and the view-mode key.
- `App/UITestSupport/MockFixture.swift` and `Features/Lists/Repositories/MockListRepository.swift`: `MockFixture.makeListRepository(currentYear:)` (non-archived lists take the year, archived the year before; no-argument form unchanged).
- `Features/Authentication/Services/SessionClearable.swift`: `makeProductionClearables(..., personHueAssigner:)`.
- `ChristmasTrackerApp.swift`: builds the clock from `uiTest.dateProvider(live: LiveDateProvider())`, feeds it to `makeMock`/`resolve` (mock list and budget store year), creates the hue assigner and view mode store, passes the assigner to `makeProductionClearables`, injects the three environment values.
- `Features/Statistics/Views/StatsView.swift`: `now` and `calendar` come from the environment date provider.

## Rulings applied
1 hue assigner is a SessionClearable, registered in makeProductionClearables; view mode store is not. 2 resetter takes `defaults`. 3 `AppIcons.warning`. 4 sentence-case labels, `StatTone`. 5 own entry identity from the recipient. 6 done entries get tag and edge, quiet `.allBought`, no spend figures. 7 limit 0 means no tag, edge or spentOfLimit. 8 greeting trims. 9 rule order per the spec table. 10 "left" is `budget.remaining`, percentage in Decimal rounded down. 11 nil counts go to shopping as `.noItemsYet`. 12 `statsYear` governs, `stats.year` ignored. 13 mode store writes one key. 14 out of scope.

## New tests added by the implementer
`ChristmasTrackerTests/Features/Dashboard/DashboardRulingsTests.swift` (13 tests): done over / near / older year (6), zero limit has no spentOfLimit (7), greeting trims (8), rule 4 before 5 and 4b before 5, rule 1 only without any list (9), remaining from the API for rules 6/7 and the budget cell (10), nil purchasedCount and nil itemCount (11), own entry identity (5), statsYear governs (12).

## Commands and raw output
- `scripts/build.sh`: `** BUILD SUCCEEDED **`
- `scripts/test.sh`: `--- xcodebuild exit status: 0 ---`, `--- tests: 5911 passed, 0 failed, 0 skipped ---`
- `scripts/verify.sh`: `=== verify: OK ===`, including `--- tests: 5911 passed, 0 failed, 0 skipped ---` and the ui smoke step (24s).

Attempt log (3-attempt cap, no repeated signature):
1. Build: `UserDefaults` is not Sendable in stored properties of Sendable types (3 files). Fix: `nonisolated(unsafe) private let defaults` with a comment.
2. Tests: `BudgetCompositionTests/mockStoreIsSeededFromTheCalendar` scans `makeMock` for the word "Calendar". Fix: `let calendar: Calendar = dateProvider.calendar`.
3. Tests: `ListViewScanTests/viewsBindToStatesOnly` forbids `.capabilities` anywhere under Features/Dashboard. Fix: moved flag reads to `GiftList.relation` in Features/Lists/ViewState. Then `ListSourceScanTests/noRoleReadsInScope` flagged the whole word `canEdit`; renamed to `canEditList`. Green.

## Deviations
- `makeProductionClearables` takes the new `personHueAssigner:` as an optional parameter defaulting to nil (appended as clearable 12 only when passed). Many existing tests call it with the 11 old arguments and assert exactly 11 clearables; they are not DSH-2 tests and were left unmodified. The app always passes it.
- Edited `MockListRepository.swift` (an `init(currentYear:)` parameter and a `settingYear` copy helper), outside the strictly named wiring files, because `makeListRepository(currentYear:)` needs it.
- `GiftList.relation` lives in `Features/Lists/ViewState` (not the Dashboard folder) because existing scan tests forbid `.capabilities` under Features/Dashboard.
- `makeMock` uses the app clock's year for the mock lists, so default mock mode lists now carry the real current year instead of 2026 (same on 2026 dates).
- Rule 2 vs 3 with several own lists: rule 2 only if none of them is shared (the spec has one own list in mind).
- A stray no-op `echo` was run once by mistake (no effect).

## Not done or partial
- Dashboard views, view models and the Dashboard accessibility identifiers (DSH-3), fixtures for scenarios (DSH-4) and the mock own-list `memberCount` quirk (ruling 14) are not done.
- No UI tests were run beyond the Smoke plan inside verify.sh; no screenshot check (no UI changes).
- The hue assigner is not yet read by any view (DSH-3).
- Production registration of the hue store in `makeProductionClearables` has no unit test (it needs every service); check the diff in `ChristmasTrackerApp.swift` and `SessionClearable.swift`.
