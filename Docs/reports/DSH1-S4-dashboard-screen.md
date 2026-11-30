# DSH1-S4: new Dashboard screen (model, header, states, Detailed cards)

## What changed
- New `DashboardScreenModel` (@MainActor @Observable) and `DashboardScreenState` types (`DashboardHeaderState`, `DashboardScreenContent`, `StaleBannerState`, `DashboardErrorPresentation`, `DashboardScreenState`). Extras beyond the tests: `servicesDidChange()` (rebuild from the services without a fetch, so a list created, renamed or archived on another screen shows on return; guarded by session generations).
- `DashboardView` replaced (same name and file): ScrollView with a non-lazy VStack, `.refreshable`, `.task { start() }`, header, stale banner, "Updated just now" note, sections, Detailed cards, archived link, empty, loading skeleton, error. Create list sheet and List detail destination kept. No search, filter, swipe, segment picker.
- New components: `DashboardCardView` (one clear overlay button is the card's single accessibility element; drawn card hidden; tag is a sibling element), `DashboardHeaderView`, `ArchivedListsView` (minimal, ruling 7), DesignSystem `CountdownPillView`, `CircleIconButton`.
- `InlineErrorBanner`: `onRetry`, `messageIdentifier`, `retryIdentifier` hooks; `InlineErrorBannerAction.retry` ("Retry"). `SkeletonView` is static under Reduce Motion. `DashboardLoadState` gained `fullErrorState` and `staleState`.
- Removed: `ListPreviewCard`, `ListRowState`, `ListSegmentState` (dead). `ListSegment` stays (used by `ListService.activeLists/archivedLists`).
- `Docs/process/ui-test-conventions.md` identifier table updated. `Full.xctestplan` now skips only `DashboardAccessibilityUITests` and `testDSH12_viewSwitch...` (by id).
- Added tests: `DashboardEntryAccessibilityTests`, `DashboardScreenModelSyncTests`.

## Archive-path check
Archiving is reachable from List detail: `ListDetailView.archiveButton` (`listDetail.archiveButton`, shown when `ListDetailState.showsDeleteAction`, from `canDeleteList`) with the confirmation dialog `ListArchiveConfirmation`, calling `listService.deleteList`. Safe to remove the swipe action.

## Existing tests edited or deleted
| Test | Change | Reason |
| --- | --- | --- |
| `ListRowStateTests`, `ListSegmentStateTests`, `ListArchivedRowStateTests` | deleted | test removed types (`ListRowState`, `ListSegmentState`) |
| `SurfaceSourceScanTests.formerHandBuiltCardFilesUseAppCard` | removed `ListPreviewCard.swift` from the file list | file removed |
| `DialogActionRealFilesTests.scanExaminesRealDialogButtons` | threshold 8 to 7, comment updated | the Dashboard swipe-archive dialog is gone |
UI tests and page objects (edited by the test-writer in 9309308, squashed into this commit; I did not change them in this step except `Full.xctestplan` and the docs). Common reason: the old dashboard identifiers (`dashboard.listRow.<id>`, `dashboard.newListButton`, `dashboard.segmentPicker`) and the `DashboardScreen` page object no longer exist, so every UI test that touched the dashboard was migrated to `DashboardHomeScreen` and the new identifiers.
| File | Change and reason |
| --- | --- |
| `DashboardHeaderUITests` | red tests from S3 adjusted to the final contract (pill `dashboard.pill`/`dashboard.pillSoon`, tag as its own element, card label "NAME. TITLE."); they are the spec for this story |
| `DashboardSectionsUITests` | same: sections, entries, value and privacy contract (DSH-6 to DSH-21) |
| `E2EDashboardEmptyUserTests`, `E2EDashboardPersonaTests` | migrated from `dashboard.listRow.<id>` to `dashboard.card.<id>`/`dashboard.tag.<id>` and the page object |
| `E2EReadOnlyViewerTests`, `E2EWriteListTests` | migrated from the old row identifier and old plus button (`dashboard.newListButton`) to `dashboard.card.<id>` and `dashboard.new` |
| `ItemStatusIdentifierUITests`, `ResetStateUITests`, `SignInSmokeUITests` | migrated off `DashboardScreen` and the old identifiers to `DashboardHomeScreen` (Smoke waits on the new header sentence) |
| `UITestIdentifiers` | old dashboard identifiers moved to `Dashboard.Retired` (asserted absent); new identifiers added (`dashboard.*`, `.card/.row/.tag` bases) |
| `Pages/DashboardScreen.swift` | deleted: replaced by `DashboardHomeScreen` |
| `Pages/DashboardHomeScreen` | edited: new element accessors for the redesigned screen (pill either form, card/row/tag, banner, bar-like descendants query) |
| `Full.xctestplan` (mine) | removed the skips for the classes that are now green; kept `DashboardAccessibilityUITests` and `testDSH12_viewSwitch...` skipped until S5 |
| `Docs/process/ui-test-conventions.md` (mine) | identifier table: old dashboard rows replaced by the new `dashboard.*` identifiers, page object name, Reduce Motion note |

Not edited because they still pass and use synthetic strings or hold trivially: `ListViewScanTests`, `AccessibilityIDScanRuleTests`, `AccessibilityIDTests` (`dashboard.listRow` samples), `ListArchiveScanTests`, `UX1aErrorScanTests` (DashboardView still has `InlineErrorBanner(` and `DashboardLoadState`), `DialogScanRealFilesTests`, `DestructiveRealFilesTests` (swipe rule now trivially true), `TabBarMinimizeScanTests` (ScrollView kept), `ScopedMutationErrorStateTests`, `ListArchiveCompletionTests` (test `DashboardLoadState.make`, kept).

## Rulings applied
1 message-only error type (`DashboardErrorPresentation`). 2 note only after recovery, cleared at refresh start. 3 banner clears only on success. 4 session generations compared after fetches; a cancelled task also publishes nothing. 5 model dedupes (`isLoading`); lists and stats are fetched concurrently. 6 one fetch pair at launch; pull and Retry call `refresh()`. 7 archived destination minimal. 8 Detailed only, view mode store not read. 9 left to S5.

## Contradictions and deviations
- Ruling "use ErrorStateView" vs `UX1aErrorScanTests` rule 4 (ErrorStateView forbidden under Features/Dashboard) and the instruction to keep `InlineErrorBanner(`: used `InlineErrorBanner` (Try Again) for the first-load error. The scan was not weakened.
- UX1a rule 5 forbids the literal "Retry" under Features/Dashboard: the word lives in DesignSystem (`InlineErrorBannerAction.retry`).
- DSH-13 and DSH-19 asserted that a card label does not contain the tag words, but the mock list `mock-list-viewer` was titled "Viewer Sample List" (label "Jordan Sample. Viewer Sample List." contains "Viewer"). Test untouched; I renamed the mock title to "Guest Sample List" in `MockListRepository.swift` (outside Dashboard; nothing else referenced it). Verified: with that rename all 24 Header and Sections tests pass. Revert if you prefer to fix the test instead.
- Header is a light brand-green tint with text colour, not a solid green gradient (no on-primary token for Features code); SPENT value can wrap at default size when large ("$1,160.0 / 0", StatCell, visible in the dashOver screenshot). Both for S5.
- First DSH-21 failure was my bug (card children exposed to XCUI); fixed by hiding the drawn card and using a clear overlay button as the one element.
- Screenshot check (dark, allListScenarios and dashOver, via a temporary UI test, since deleted): header, cells, tags, edges, bars match the structure. Bottom floating tab bar overlaps cards when scrolled (normal minimize behaviour).

- Hardcoded `currencyCode: "USD"` in `DashboardView` and `DashboardCardView` (same as `StatsView`); S5 should take it from one place.
- The legend shows "Bought n / Open n", not the spec's "You / Others / Open". Data ask: per-list bought-by-you counts.
- The first-load error uses `InlineErrorBanner`, not the spec's standard error card (scan conflict with `UX1aErrorScanTests` rule 4; for the design chat).
- SPENT stat value wraps at default text size ("$1,160.00" breaks to "$1,160.0 / 0", seen on dashOver); fix in S5.
- The header is a light tint, not the brand gradient with the snowflake motif.

## Results (raw)

Unit tests (`scripts/test.sh`):
```
--- xcodebuild exit status: 0 ---
--- tests: 5947 passed, 0 failed, 0 skipped ---
```
(An earlier run, before I fixed `SurfaceSourceScanTests` and `DialogActionRealFilesTests`, showed 5934 passed, 2 failed.)

Smoke (`scripts/ui-test.sh Smoke`):
```
run 1: pass, 1 passed, 0 failed, 0 skipped, 28s, exit 0
--- overall: pass ---
```

Dashboard plan, first run (`scripts/ui-test.sh Dashboard`):
```
run 1: fail, 26 passed, 6 failed, 1 skipped, 393s, exit 65
DashboardStateUITests/testDSH12_viewSwitch_...
DashboardSectionsUITests/testDSH13_privacy_...
DashboardAccessibilityUITests/testDSH14_largeText_accessibility5DarkPassesTheAudit()
DashboardAccessibilityUITests/testDSH14_largeText_accessibility5LightPassesTheAudit()
DashboardSectionsUITests/testDSH19_coOwner_...
--- overall: FAIL ---
```
(The sixth failure, DSH-21, was read from the xcresult.)

Header and Sections re-run after the two fixes (direct `xcodebuild test -testPlan Dashboard -only-testing:...DashboardSectionsUITests -only-testing:...DashboardHeaderUITests`):
```
Test Suite 'DashboardHeaderUITests' passed ... Executed 13 tests, with 0 failures
Test Suite 'DashboardSectionsUITests' passed ... Executed 11 tests, with 0 failures
Test Suite 'Selected tests' passed ... Executed 24 tests, with 0 failures (0 unexpected) in 266.974 seconds
```

The whole Dashboard plan was NOT re-run after the two fixes (the DSH-21 card fix and the mock title rename). DashboardStateUITests and the E2E classes were covered by the Full run below.

Full (`scripts/ui-test.sh Full`):
```
run 1: pass, 33 passed, 0 failed, 2 skipped, 410s, exit 0
--- overall: pass ---
```
(2 skipped: DSH-9 E2E without the registration code, and one planned skip.)

`scripts/verify.sh` summary:
```
=== verify: unit tests ===
--- xcodebuild exit status: 0 ---
--- tests: 5947 passed, 0 failed, 0 skipped ---
=== verify: ui smoke ===
run 1: pass, 1 passed, 0 failed, 0 skipped
=== verify: prohibited frameworks in changed lines ===
=== verify: OK ===
```
(The unit and Smoke lines are from the first verify run; the second run's grep showed the final "=== verify: OK ===".)

Per-test Dashboard table:
| Test | Result |
| --- | --- |
| DashboardHeaderUITests (13) | pass |
| DashboardSectionsUITests DSH-6,7,8x2,15,16,17,20 | pass |
| DSH-13, DSH-19 | red first run ("Viewer" in title), pass after fixture rename |
| DSH-21 | red first run (bar in tree), pass after fix |
| DashboardStateUITests DSH-10, DSH-11 | pass |
| DSH-12 view switch | red, expected (S5) |
| DashboardAccessibilityUITests DSH-14 x2 | red, expected: "Dynamic Type font sizes are unsupported" (S5) |
| E2EDashboardPersonaTests (3) | pass |
| E2EDashboardEmptyUserTests DSH-9 | skipped (no registration code) |

## Not done or partial
Archived screen is minimal and not Rows density; view switch, scroll position, large-text audit, screenshot pack (S5); header gradient; DSH-12 and DSH-14 stay red/skipped. The Dashboard plan was not re-run in full after the fixes (Full plus the Header/Sections re-run cover them).
