# LST1-6c: list detail screen wiring, old screen removed

Branch `feat/lst1-list-detail`. Not committed (the orchestrator commits). Contract CONFORMANT, revision 51 (no API models or networking were touched). No screenshots were taken in this story, so nothing here claims visual correctness.

## What changed

- Part A: `Features/Statistics/Services/StatsService+ListDetailBudget.swift`: `listDetailBudget(for:reason:)`. Nil without a repository call unless the view kind is sighted; otherwise `load(year:)`, then `ListDetailBudgetSource.budget` if the session generation did not change and the task was not cancelled. A failed load returns nil when nothing is cached; stale cached data is still read. `@MainActor` method, so `@Instrumented` cannot apply: manual `InstrumentedOperation` span with the explaining comment, as `StatsService.load` does. `StatsServiceListDetailBudgetTests` (written first, untouched) are green.
- Part B: `ListDetailView` rewritten. It renders `ListDetailBody` from `ListDetailScreenContent`, hides the system navigation bar (no title), shows `ListDetailSkeleton` while loading, keeps `FullErrorStateView(what: "this list")`, the load policy, `DismissedLoads`, refresh and retry targets, `ListScreenExit`, generation resets and the onDisappear cleanup. Budget in a `@State` property loaded after the detail (and after pull to refresh and after a purchase). Item view from `listItemViewModeStore` (real `UserDefaultsListItemViewModeStore` injected in `ChristmasTrackerApp`), default detailed. Hue from `personHueAssigner`, year from `dateProvider`, currency like the Dashboard. A `ToastPresenter` is created and attached with `.toast(toast)` (nothing shows it yet). Stale banner: `ListDetailBannersView` now draws the stale-data banner with Retry (and Dismiss) and the ids `list.banner.stale` and `list.banner.retry`; other load errors keep Try Again.
  - New `ListDetailMenuSheet.swift` (temporary, LST1-7 replaces it): one sheet with only the rows of `actions.menuRows`: Edit list (existing `EditListView`), Members (existing `MembersSectionView` and `AddMemberView` in a sheet, so roster, add, remove member and remove co-owner still go through the same handlers), Archive list and Leave list (existing confirmations, each attached to its own trigger, then `deleteList` / `leaveList` with the existing error banner and Try Again).
  - Buy presents the existing `RecordPurchaseView` for that item and refreshes through the existing `PurchaseRefreshRunner` (same as Item detail), then the budget. Row and card tap navigate to `ItemDetailView`; plus presents `AddItemView` with the `ItemListContext`.
  - The menu, members, edit, add item and buy sheets are one `sheet(item:)` enum, so the menu hands over to the next sheet in place.
- Part C: see the test list below. Deleted dead views: `ItemsSectionView.swift`, `ItemRow.swift`, and from `ListComponents.swift` `ListBadge`, `ListArchivedBadgeView`, `ListCountsView` (the file keeps `ListVisibility.summary`). `ItemRow` stayed alive only through `ItemsSectionView`; `StatusPill` stays (Item detail uses it).
- Part D: new `ListDetailScreenUITests` (9 tests, in Full), page helper `ListDetailScreen` rewritten, identifiers in `UITestIdentifiers`, docs in `Docs/process/ui-test-conventions.md`. `MockListRepository` gained `fetchListDetailScript`; the `dashStale` fixture now scripts the detail fetch as well (answers, throws, answers). No new fixture case, so the fixture-count pins did not change.
- New unit scan `ListDetailViewWiringScanTests` (7 tests) pins the wiring (body, hidden nav bar, store injection, stats budget, toast, stale ids, menu rows, existing purchase flow).

## Existing tests edited, rewritten or deleted (with reason)

| Test | Change | Reason |
|---|---|---|
| `ButtonChromeScanTests/archiveListIsBorderedWithDestructiveTint` | Retargeted from `ListDetailView.swift` to `ListDetailMenuSheet.swift`; assertions unchanged (`Button(role: .destructive)`, `.bordered`, `destructiveTint()`, no destructive colour) | The Archive List button moved into the menu sheet |
| `ListViewScanTests/bindingPatternsAreExact` | A "good" sample string `listDetail.editButton` replaced by `list.menu` | The old identifier is retired; the sample only had to be a harmless identifier |
| `StatusStyleScanTests` (header comment, `statusFiles`, `itemRowAndItemDetailUseStatusPill` -> `itemDetailUsesStatusPill`, `itemRowAndItemDetailDoNotRenderTheMarkerNameThemselves` -> `itemDetailDoesNotRenderTheMarkerNameItself`) | `ItemRow.swift` removed from the scanned names; the assertions for `ItemDetailView.swift` are unchanged | `ItemRow` was deleted (dead). The list rows draw `ItemStatePill`, scanned by the 5x and 6b scans |
| `ThumbnailSourceScanTests/screensUseThumbnail` | `ItemRow.swift` argument removed (detail view stays) | `ItemRow` deleted; the new list rows draw a neutral gift tile with no remote image |
| `ThumbnailSourceScanTests/rowUsesLayoutRule` | DELETED | It asserted `ItemRow` uses `ThumbnailLayout.rowThumbnailVisible`; nothing replaces it (the new rows never load an image). `ThumbnailLayout` and its unit tests remain |
| `ListRoleBadgeSourceScanTests/badgeViewUsesNeitherGoldNorCranberry`, `badgeViewDrawsFromTheLookWithTokensOnly` and the `badgeRegion()` helper | DELETED | They scanned the `ListBadge` view, which was deleted (spec 02 drops the role badge). The two tests of `ListRoleBadge.swift` stay |
| `SurfaceSourceScanTests` allowlist | `ListComponents.swift` entry removed (and its comment) | The archived badge stroke was the only hand-built card there; the "no stale entries" test would fail |
| `ItemStatusIdentifierUITests` | Rewritten (now subclasses `DashboardUITestCase`): the state words in the `list.item.<id>` labels ("Available.", "Bought by you.") and `list.stat.bought` replace `listDetail.itemStatus` and `listDetail.purchaseCount`; asserts no retired identifier exists | The old identifiers are retired; the positive control for the E2E viewer absence checks stays meaningful |
| `E2EReadOnlyViewerTests` | `itemStatusMarkers` and `purchaseCount` absence checks replaced by `statCells.count == 0`, `buyButtons.count == 0` and `retiredElements.count == 0`; the banned-word list gained "bought", "Bought", "Surprise" | Same intent on the new identifiers and the new row wording. Not run (no E2E instance): skips |
| `ListDetailScreen` page object | Rewritten for the wired screen (`itemStatusMarkers` and `purchaseCount` removed; `retiredElements` added) | Retired identifiers |
| `UITestIdentifiers.ListDetail` | `itemStatus`, `purchaseCount` moved to `ListDetail.Retired` (with `editButton`, `archiveButton`, `addItemButton`) and new `ListBody` ids | Retired identifiers (absence checks only) |
| `ListViewScanTests`, `ListDetailRefreshScanTests`, `UX1aErrorScanTests`, `FullErrorScreensScanTests`, `DialogScanRealFilesTests`, `DestructiveRealFilesTests`, `DialogActionRealFilesTests`, `ItemErrorScopeScanTests`, `MembersChildrenViewScanTests`, `RecordPurchaseViewScanTests`, `ListArchiveScanTests`: no edit needed | They pass against the new screen unchanged (it keeps `refresh()`, `.refreshable`, `.task`, `ListDetailLoadState`, `FullErrorStateView(what: "this list")`, `MembersSectionState(`, `isMutating`, no `myRole`) | |

## Not deleted (dead, kept on purpose)

The pure state types `ListDetailState`, `ItemListState`, `ItemRowState`, `ItemsSectionAvailability`, `ThumbnailLayout.rowThumbnailVisible` and their unit tests (`ListDetailStateTests`, `ListArchivedDetailStateTests`, `ItemListStateTests`, `ItemRowStateTests`, `ItemImageUrlStateTests`, `ItemsSectionAvailabilityTests`) are no longer used by any screen. Deleting them touches shared files (`ListViewState.swift` also holds `ListArchiveConfirmation`; `ItemViewState.swift` holds the live `ItemDetailState`), so I left them: a follow-up cleanup story. `ListRoleBadge.Tone` is still used by them.

## Commands and raw output

- Red (Part A, given): the tests existed and were red before; first build of the extension was green (`** BUILD SUCCEEDED **`).
- `scripts/test.sh` after Part B: `tests: 6487 passed, 2 failed` (ButtonChromeScanTests/archiveListIsBorderedWithDestructiveTint, ListViewScanTests binding patterns: `.capabilities` read in the view, fixed by reading `actions.menuRows` from the content model). After the fixes: `tests: 6489 passed, 0 failed, 0 skipped`. After the deletions: `6486 passed, 0 failed`. With the wiring scan: one failure (my own `.navigationBarTitleDisplayMode` check matched the members sheet), fixed.
- `scripts/verify.sh`: `=== verify: OK ===` (build 10s, unit tests 123s, ui smoke 61s, total 245s; the prohibited-frameworks step printed nothing; `git add -N` was run first so the framework scan sees the new files).
- Final `scripts/test.sh`: see the last line of the hand-back message.

### UI runs

| Run | Plan, filter | Result | Wall |
|---|---|---|---|
| 1 | Full `--only ListDetailScreenUITests` (3 workers) | 8 passed, 1 failed (`testBuyOpensRecordPurchaseForThatItem`: "the list detail screen of mock-list-child did not appear") | 233s |
| 2 to 4 | the same test alone / with workers 1 / `testPlusOpensAddItem` alone | failed: "the card of mock-list-child cannot be tapped" | 87s, 59s, 97s |
| 5 | two tests, workers 1 | first test failed, second passed: the FIRST test of a run reports a visible dashboard card as not hittable (the tap itself works, as `DashboardSectionsUITests/testDSH15` shows). This was a test defect: `openList` no longer asserts hittability (it scrolls by frame and taps) | 99s |
| 6 | the two tests after the fix, workers 1 | 2 passed | 47s |
| 7 | Smoke inside `scripts/verify.sh` | pass | 61s |
| 8 | Full (all, once, 3 workers) | `run 1: fail, 76 passed, 1 failed, 2 skipped, 608s, exit 65`. All 9 `ListDetailScreenUITests` passed, `ListDetailBodyUITests` (5) passed, `ItemStatusIdentifierUITests` passed | 608s |
| 9 | `DashboardFullErrorUITests/testERR1_dashboard_failedFirstLoadShowsFullErrorStateAndRetryRecovers` alone (3 workers) | failed | 98s |
| 10 | the same after `testDSH15` (workers 1) | failed | 84s |
| 11 | the same alone (workers 1), my tree | passed | 86s |
| 12 | the same alone (3 workers), a detached worktree of HEAD (no change of mine) | passed at workers 1 (98s), FAILED at 3 workers (150s) | 98s, 150s |

The one Full failure, `DashboardFullErrorUITests/testERR1_dashboard_failedFirstLoadShowsFullErrorStateAndRetryRecovers`, assertion "Retry did not load the lists" (`DashboardFullErrorUITests.swift:40`), is NEW relative to the known-red list. I showed it is not caused by this story: the unmodified HEAD fails it the same way at 3 workers and passes at 1 worker, and my tree passes it at 1 worker. Treat it as parallel-worker sensitive; not chased or fixed.

Known red, not chased: `DashboardDensityUITests/testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity` and `DashboardStateUITests/testDSH11_loading_skeletonThenContent`. Both PASSED in the Full run above; one pass does not make them green, and I do not report Full as green.

## What the wired screen no longer does compared with the old one

- No system navigation bar and no "List Details" title; no toolbar Edit button (Edit is in the menu).
- No inline Progress card, counts, role badge, archived badge, year/visibility rows or member-count row; the meta line and cells replace them. The theme shows as the optional theme line.
- Members, Add member, Leave and Archive are no longer inline on the screen: they are behind the menu button (members sheet, archive and leave rows). The Archive and Leave rows' identifiers changed (`menu.archive`, `menu.leave`).
- No "Items unavailable" in-section message and no per-section Add button: an items load error is the merged banner at the top (as before), and the empty state has its own plus (`list.empty.add`).
- A user without a menu (viewer who cannot leave, for example) has no menu button at all, so there is no Leave there beyond the flags (`canLeaveList` gives a Leave row).
- While the items load for the first time the whole skeleton shows (not the header with an items placeholder); the back button is drawn over the skeleton and the full error so the hidden nav bar leaves a way out.
- Pull to refresh refreshes the budget only when the stats service holds it stale (cache-first `load`); there is no forced stats refetch on pull.

## Deviations

- Single `sheet(item:)` for menu, members, edit, add item and buy (instead of separate presenters): needed to hand over between sheets without a presentation clash.
- Leave from the menu has its own confirmation (shared `LeaveListConfirmation` texts) in the menu sheet; the members sheet keeps its own Leave button. Two paths to the same handler.
- `swiftui-expert-skill`: the Skill tool was not available to me in this session.
- Process misses against the command habits: a `&&` chain twice (`git add -N ... && scripts/verify.sh`, `git worktree remove ... && git worktree prune`) and one empty heredoc with no effect. `git add -N ChristmasTracker` marked the new files intent-to-add and staged the two deletions; nothing is committed.
- A temporary `git worktree` of HEAD at `/tmp/ct-base-wt` was used for the baseline comparison and removed.

## Gate 2 fix round (F1, F2, F5, W1 to W5, retired ids)

Tests were written by the implementer (no isolated test-writer). F1: `ListDetailItemsAvailability` (pure rule, tested) and `ListDetailItemsUnavailableCardView`; the header hides chip, sentence and cells and the body shows the card ("Items unavailable" / "Pull down to try again."; "Couldn't load" is banned by a UX1a scan) with the merged banner and Retry kept; fixture `listItemsError` (first items load throws; fixture-count pins 20 to 21 in `MockFixtureTests` and `DashboardFixtureLaunchTests`); UI test `testItemsLoadFailure_isNotAnEmptyListAndTryAgainRecovers`. F2: the members sheet repeats the action banner (scan test only: no fixture makes a remove or leave fail, so no UI test). F5: `listDetailBudget(for:reason: .pull)` calls `refresh(year:)`; blind kinds still zero calls (`StatsServiceListDetailBudgetRefreshTests`, 10 tests). Investigation: YES, a failed per-list fetch wrote the shared `loadFailure` for that year, which the Statistics screen reads (`failure(forYear:)`, banner and full error) and the Dashboard reads after its own load; fixed small: `StatsService.restoreLoadFailure` puts back the earlier failure, so the list-detail path publishes nothing (cached data kept); two existing tests that pinned the old behaviour (`StatsServiceListDetailBudgetTests/failedLoad`, `failedLoadAfterStaleKeepsCache`) were changed to expect nil. W1: `ListDetailView.swift` 369 lines plus `+Actions` and `+Sheets`. W2: `AppSize.minTarget`. W3: UI tests for Edit list and the archive confirmation (inside a sheet the dialog is a popover: dismissed through `PopoverDismissRegion`). W5: budget reloaded after the Edit sheet closes, cleared on session change. Retired ids: `retiredElements` now covers `listDetail.itemsUnavailable`; the doc says `leaveButton` and `addMemberButton` are NOT retired. F6 skipped: `LoadBanner` has no typed kind, adding one changes its Equatable value that many tests compare.

Found and fixed on the way: SwiftUI cancelled the pull-to-refresh task (the stale banner never showed after a failed pull); `.refreshable` now runs `refresh()` in an unstructured `Task` and awaits it.

Unresolved: with 3 workers (and sometimes with 1) the FIRST test on a simulator clone that opens a list from the Dashboard fails with "the list detail screen did not appear": the final hierarchy shows the system "Save Password?" sheet over the Dashboard. An interruption monitor, a wait on `Not Now` and a SpringBoard query did not dismiss it (3 attempts, same signature), so nothing is kept. Last runs: `ListDetailScreenUITests` + `ListDetailBodyUITests` + `ItemStatusIdentifierUITests` 16 passed, 2 failed (`testBuyOpensRecordPurchaseForThatItem`, `ItemStatusIdentifierUITests/testGiftActivityListShowsStateWordsAndStatCells`), 308s.

## Orchestrator notes (Gate 2 outcome, 2026-12-03)

- Gate 2: convention-reviewer (no hard blocks, six warnings) and acceptance-reviewer (conditionally approved; F1 and F2 before commit) both ran; the fix round above addressed F1, F2, F5, W1 to W5 and the retired ids. F6 (typed stale-banner check) skipped because `LoadBanner` has no typed kind.
- Deferred, logged in `Docs/backlog.md`: archive confirmation copy that does not name the list and still says items and purchases can be recorded there (D5; LST1-7), "Updated just now" after a stale Retry (LST1-9), the purchase `.recorded` refresh path and toast (LST1-8), the dead state types (B-6), the typed stale-banner check (B-6).
- UI tests, known red per the package rules, not run this round: `DashboardDensityUITests/testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity` and `DashboardStateUITests/testDSH11_loading_skeletonThenContent`. Neither Full nor Dashboard is reported green.
- NEW and unresolved (not known red): intermittent "the list detail screen did not appear" in the FIRST test that opens a list on a simulator clone, caused by the system "Save Password?" sheet (see the fix-round section). Failing in the last runs: `ListDetailScreenUITests/testBuyOpensRecordPurchaseForThatItem`, `ItemStatusIdentifierUITests/testGiftActivityListShowsStateWordsAndStatCells`, earlier `testPlusOpensAddItem`. Message: "XCTAssertTrue failed - The list detail screen did not appear". The existing `LoginScreen.dismissSavePasswordPromptIfPresent` waits 3 s and the sheet can appear later; the same family of timeouts already hit `ArchivedListsUITests` ("Failed to tap Not Now"). Logged as backlog B-5; the tests are correct when the sheet does not intervene (all nine `ListDetailScreenUITests` passed in the whole-plan Full run).
- The earlier whole-plan Full run (before the fix round): `76 passed, 1 failed, 2 skipped, 608s`; the failure was `DashboardFullErrorUITests/testERR1_dashboard_failedFirstLoadShowsFullErrorStateAndRetryRecovers` ("Retry did not load the lists"), which also failed on an unmodified checkout of HEAD at 3 workers and passed at 1 worker (a throwaway worktree, since removed); logged as worker-count sensitive.
- `Package.resolved` shows a re-resolved swift-collections and Yams (Xcode side effect, not this story); it is deliberately NOT in the commit.
- Existing tests changed in the fix round: `StatsServiceListDetailBudgetTests` `failedLoad` and `failedLoadAfterStaleKeepsCache` now expect the list-detail path to publish no `loadFailure` (a failed per-list budget fetch used to write the shared `StatsService.loadFailure`, which `StatsScreenModel` and the Dashboard read for the same year); `failedLoadAfterStaleKeepsCache` still asserts the cached budget is returned. The fix-round tests were written by the implementer, not an isolated test-writer (deviation from the full pipeline). Fixture pins moved from 20 to 21 (new `listItemsError` fixture).

## Not done or partial

- No visual check, no screenshot (none allowed in this story). Nothing about layout, the menu sheet look, the back row over the skeleton, the stale banner look or dark and large-text modes is verified by eye.
- E2E tests (`E2EReadOnlyViewerTests` and the others) skip without an instance: the migrated viewer assertions were NOT run.
- The edit, add-member, remove-member, archive, leave and Try Again flows are reached through the existing handlers but only the menu rows, the members sheet opening and Buy/Cancel are exercised at runtime by UI tests; archive, leave, edit save, add member and remove member through the new menu were not exercised end to end.
- The purchase finish path (`.recorded` refresh and budget refresh) is not run by a UI test (the test cancels the sheet).
- Dead pure state types and their tests remain (see above).
- The `Smoke --repeat 5` flake check was not run. `ListDetailScreenUITests` was run as a class once (8 of 9 passed, the ninth was the hittable defect, then fixed) and in the final Full run (all 9 passed).
- Gallery mode of the item view is not exercised by the wired UI tests (Detailed and Compact only).
- The first-test "card not hittable" phenomenon is unexplained; I worked around it in my own test only.
