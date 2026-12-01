# ERR1-E2 red tests

Branch `feat/err1-full-error-state` (base ad55e83). No production code touched. Nothing committed.

## New interfaces assumed (for the implementer brief)

| Name | Signature | Screen |
|---|---|---|
| `DashboardLoadState.fullErrorState(message:)` | CHANGED return type: `static func fullErrorState(message: String) -> FullErrorState` (was `InlineErrorBannerState`); must equal `FullErrorState(what: "your lists", message: message)` | Dashboard |
| `StatsScreenModel.fullErrorState` | `var fullErrorState: FullErrorState?` (what "your stats"). Non-nil only when nothing is on screen and the policy outcome is `.fullError`. `failureBanner` stays but is nil for the `.fullError` outcome (it keeps only the `banners.first` fallback, an InlineErrorBanner). | Stats |
| `PurchaseHistoryModel.fullErrorState` | `var fullErrorState: FullErrorState?` (what "your purchases"), non-nil when `loadPhase == .failed` and a failure exists (including the notFound bypass). It REPLACES `failureBanner`, which must be removed (tests no longer reference it). `PurchaseHistoryFailureBanners.fullError(for:)` can return `FullErrorState?`. | Purchase history |
| `MockFixture.dashFullError` (UI test fixture, `ChristmasTracker/App/UITestSupport/`) | new case, raw string `"dashFullError"`: `MockListRepository(currentYear:, fetchListsScript: [false, true])` (first load throws, Retry succeeds); budget seed nil; no extra data fixture | Dashboard (UI test) |

Budget editor, List detail, Create list, Item detail, Children need no new accessor; they are covered by the source scan. For the other screens the nouns are checked as literal `what: "<noun>"` in the view file or its listed view-state file.

## Files edited or added (every file)

Added:
- `ChristmasTracker/ChristmasTrackerTests/Features/Shared/FullErrorScreensScanTests.swift`: scanner proofs on synthetic strings plus on-disk scans of the eight screen files: (1) each references `FullErrorStateView(`; (2) each builds its `FullErrorState` with `what: "<noun>"` (view file or its view-state file); (3) no `InlineErrorBanner(` call is built for the full-error branch (window: previous line and next four lines must not name `fullError`, `fullErrorContent`, `notLoaded`, or inside the call `fullErrorState`; per-screen extras: Children `loadBanner(fullError`, Purchase history `model.failureBanner`, Budget editor `InlineErrorBannerState(message: reason`); Stats is exempt from (3) because it keeps `failureBanner` for the two-banner fallback; (4) StatsView renders `model.fullErrorState` and still `staleBanners`.
- `ChristmasTracker/ChristmasTrackerUITests/DashboardFullErrorUITests.swift`: mock-lane UI test, fixture `dashFullError`, asserts `dashboard.error` label contains "Couldn't load your lists" and "Nothing was lost", a "Retry" button, no "Try Again" button, then Retry loads the card.

Edited (disclosed):
- `ChristmasTrackerTests/Features/Shared/UX1aErrorScanTests.swift`: header comments (rule 4, new rule 7, DesignSystem note); new `ownErrorTilePattern` (`exclamationmark\.circle|Couldn.t load`) with synthetic fires/quiet tests and an on-disk `noOwnErrorTile` over the same scope folders; new on-disk test `errorStateViewIsDeleted`; two synthetic rule 4 additions (fires on `ErrorStateView(icon:...)`; quiet on `FullErrorStateView(...)`, its declaration, and `FullErrorState(what:...)`). Rules 5 and 6 untouched. Note: the rule 4 regex already uses `\b`, so `FullErrorStateView` was never matched; the "allowed" change is therefore pinned by the new quiet cases and needed no regex edit.
- `ChristmasTrackerTests/DesignSystem/TypographySourceScanTests.swift`: removed `ErrorStateView.swift` from `identifierSizeAllowlist` (FullErrorStateView has no `@ScaledMetric`).
- `ChristmasTrackerTests/DesignSystem/ButtonChromeScanTests.swift`: `ErrorStateView.swift` replaced by `FullErrorStateView.swift` in `primaryButtonFiles` and in the corner-radius file list.
- `ChristmasTrackerTests/DesignSystem/SurfaceSourceScanTests.swift`: test renamed `fullErrorStateViewUsesTheDestructiveTokenAndNoRed` pointing at `FullErrorStateView.swift`; `stateScreensUseThePrimaryBackgroundToken` file list swapped.
- `ChristmasTrackerTests/Features/Shared/DestructiveRealFilesTests.swift`: two comments only.
- `ChristmasTrackerTests/Features/Dashboard/DashboardEntryAccessibilityTests.swift`: `fullErrorState()` now expects a `FullErrorState` (what "your lists", title, message, "Retry").
- `ChristmasTrackerTests/Features/Statistics/StatsScreenModelLoadTests.swift`, `StatsScreenModelPolicyBannerTests.swift`, `StatsScreenModelLifecycleFailureTests.swift`: full-error assertions moved from `failureBanner` (InlineErrorBannerState) to `fullErrorState` (FullErrorState "your stats"); `failureBanner == nil` asserted on the full-error outcome. Header comment of the policy test updated. All `failureBanner == nil` lines elsewhere are unchanged.
- `ChristmasTrackerTests/Features/PurchaseHistory/Model/PurchaseHistoryModel{Initial,Load,Refresh,Filter,Paging,Session}Tests.swift`: mechanical rename `failureBanner` to `fullErrorState`; `.actions == [.tryAgain]` became `.actionTitle == "Retry"`; one added assertion `title == "Couldn't load your purchases"` (LoadTests).
- `ChristmasTrackerUITests/UITestIdentifiers.swift`: added `Dashboard.error = "dashboard.error"` (existing identifier, now named).
- `ChristmasTrackerUITests/Pages/DashboardHomeScreen.swift`: added `fullError`, `fullErrorRetry`, `oldTryAgain`.

Existing UI tests: none looked at the old full-error banner (the only banner UI test, `DashboardStateUITests`, is the stale banner and is unchanged). There was no dashboard error fixture, hence `dashFullError`.

## Commands and raw output

The unit-test target does not compile now (the interface edits above), so a run of `scripts/test.sh ChristmasTrackerTests/FullErrorScreensScanTests ChristmasTrackerTests/UX1aErrorScanTests` ends:

```
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
WARNING: no tests ran
```
with 66 `error:` lines, all of the kind `value of type 'StatsScreenModel' has no member 'fullErrorState'`, `value of type 'PurchaseHistoryModel' has no member 'fullErrorState'`, and `DashboardEntryAccessibilityTests.swift:96:56: cannot convert value of type 'InlineErrorBannerState' to specified type 'FullErrorState'`. No compile error is in a scan test file.

To prove the scans themselves, I temporarily reverted the Dashboard, PurchaseHistory and Statistics test edits (saved as a patch, then re-applied; `git status` shows all 16 changed paths again), and ran `scripts/test.sh` with FullErrorScreensScanTests, UX1aErrorScanTests, ButtonChromeScanTests, SurfaceSourceScanTests, TypographySourceScanTests, DestructiveRealFilesTests:

```
Suite "Full error screens scan Tests" failed ... with 24 issues.
Suite "Typography source scan Tests" failed ... with 1 issue.
Suite "UX1a error scan Tests" failed ... with 1 issue.
Test run with 80 tests in 6 suites failed after 4.831 seconds with 26 issues.
Button chrome scans, Surface source scans, Destructive real files Tests: passed
```

## Which assertions are red and why

- FullErrorScreensScanTests: all eight screens lack `FullErrorStateView(` (8 issues) and the `what:` noun (8); 7 of 7 non-Stats screens still build an InlineErrorBanner for the full-error branch; StatsView lacks `model.fullErrorState`. Synthetic proofs pass.
- UX1aErrorScanTests `errorStateViewIsDeleted`: `ErrorStateView.swift` still exists. Rule 7 on-disk and rule 4 additions are green now (no scoped file has the icon or literal; guards against regressions). 
- TypographySourceScanTests identifier-size test: `ErrorStateView.swift` still uses an identifier-sized font and is no longer allowlisted; goes green when the file is deleted.
- Dashboard, Stats, Purchase history model tests: red by compile failure until the interfaces above exist.
- ButtonChrome, Surface, Destructive tests: green now against FullErrorStateView (they are re-pointed, not newly failing). They only fail if `ErrorStateView.swift` references return.
- UI test `DashboardFullErrorUITests`: not run (no UI plans, per instructions). It fails until the fixture and the dashboard migration exist. Compile of the UI target was not checked.

## Production use of ErrorStateView

`grep` over `ChristmasTracker/`: nothing outside `DesignSystem/Components/ErrorStateView.swift` itself (its own previews) references `ErrorStateView(`. It can be deleted outright.

## Not done or partial

- The UI test target was not compiled or run. `Dashboard.xctestplan` lists classes explicitly; `DashboardFullErrorUITests` is NOT added to it (plan file is outside my scope), so the implementer or Orchestrator must add it.
- Two-banner no-data outcome on Stats (stats and budgets failing in different categories with nothing cached, still an InlineErrorBanner via `failureBanner`) has no new test; I did not find a cheap way to build it. Stale and merged paths are covered by existing tests that I did not touch.
- No unit-level test for the Budget editor, List detail, Create list, Item detail or Children presentation beyond the source scan; their view state has no pure full-error accessor, and I did not invent one. The Item detail `.notLoaded` case is scanned as a full-error marker (`notLoaded` near an InlineErrorBanner( fails); the implementer should render it with FullErrorStateView too (noun "this item").
- The source scan matches text; the window rule can false-flag if an unrelated InlineErrorBanner( sits next to a `fullError` identifier. Tell me if it does.
- `PurchaseHistoryView.swift` contains the literal "Couldn't load more. Try again." (paging footer). It is outside the UX1a scoped folders so rule 7 does not flag it; the noun scan does not flag it either.
- Rule 4's `ErrorStateView` ban and the Typography/Button/Surface edits are only fully meaningful once `ErrorStateView.swift` is deleted.

## Follow-up: three assertions updated after migration

Tests only; no production code touched. Not committed.

1. `ChristmasTrackerTests/App/UITestSupport/MockFixtureTests.swift`, `caseCount`
   - Before: test name "there are exactly eighteen fixtures"; `count == 18`; `Set(rawValues).count == 18`.
   - After: name "there are exactly nineteen fixtures"; `count == 19`; `Set(rawValues).count == 19`; plus `Set(rawValues).contains("dashFullError")`.
2. `ChristmasTrackerTests/App/UITestSupport/DashboardFixtureLaunchTests.swift`, `caseCount`
   - Before: name "the fixture list has 18 distinct cases: the four old ones and the fourteen dashboard ones"; `count == 18`; set count `== 18`.
   - After: name "the fixture list has 19 distinct cases: the four old ones, the fourteen dashboard ones and dashFullError"; `count == 19`; set count `== 19`; plus `contains("dashFullError")`.
3. `ChristmasTrackerTests/Features/Shared/UX1aErrorScanTests.swift`, rule 6 `screensUseInlineErrorBanner`
   - Before: file list contained `"ListDetailView.swift"`.
   - After: that entry is `"ListDetailBannersView.swift"`. Verified by reading: `ListDetailBannersView.swift` builds `InlineErrorBanner(` twice (stale/load and action banners), and `ListDetailView.swift` line 242 uses `ListDetailBannersView(`. The other rule 6 test (`loadScreensUsePureStates`) still checks `ListDetailView.swift` for `ListDetailLoadState` and is unchanged.

Command: `scripts/test.sh ChristmasTrackerTests/MockFixtureTests ChristmasTrackerTests/DashboardFixtureLaunchTests ChristmasTrackerTests/UX1aErrorScanTests`

```
--- xcodebuild exit status: 0 ---
--- tests: 44 passed, 0 failed, 0 skipped ---
--- test run: 30s of test execution ---
```

### Not done or partial

- Only these three suites were run, not the full unit suite or scripts/verify.sh.
- Rule 6 no longer checks that `ListDetailView.swift` itself has no literal; it only checks that the banners view builds `InlineErrorBanner(`. That `ListDetailView` uses the banners view is verified by reading, not by a test.
- UI tests not run.
