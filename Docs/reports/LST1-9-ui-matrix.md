# LST1-9: fixtures, UI test matrix and screenshot packs (list detail)

Branch `feat/lst1-list-detail`. Solo path (test and fixture work; no production behaviour changed). Brief: `Docs/reports/LST1-9-gate1.md`. Contract CONFORMANT, revision 51. No production bug was found by the new tests. No screenshots were taken or looked at, so there are no visual claims.

## What changed

- Fixtures (`MockFixture`, count pins 23 to 26): `listScenarios` (standard lists plus ten extra current-year lists: empty, empty recipient, all bought, priorities 1, 4, 4, 8 with a name tie, one of every item state, 14 items, a total-level-warning-only list, a lost-response item and a ghost item, a roster containing the signed-in `mock-test`, a contrived co-owner-is-me list), `listOlderYear` (the previous year's list with a budget for that year: limit 200, spent 300), `listActionErrors` (`listMembers` plus a first co-owner removal and a first Archive that throw).
- Mock hooks: `MockListRepository.failingCoOwnerRemovals`, `failingDeletes`, `capabilities(forListId:)` for the extra lists; `MockPurchaseRecorder` lost-response items (record, then throw `.unconfirmed` once), `MockPurchaseRules.recipientLimit(for:)`, `MockPurchaseAccess` searching the extra items; `MockBudgetStore.Seed` `priorYearHasBudget` / `.olderYear` (this file is outside the Gate 1 file list, needed only for the older-year spend cell; ratified by the Orchestrator, mock-only); `MockDashboardData.listOlderYear`.
- UI test classes (Full plan, mock lane, no fixed sleeps): `ListDetailStatesUITests` (14), `ListDetailPrivacyUITests` (4), `ListDetailFailuresUITests` (4), `ListDetailPurchasePathsUITests` (7), `ListDetailPersonasUITests` (3), `ListDetailItemViewUITests` (1), `ListDetailLargeTextUITests` (6, plus the system-size menu test), with `ListDetailUITestCase`, page-object additions and `UITestIdentifiers` additions.
- Screenshot packs, compiled but NOT run: `ListDetailSheetsScreenshotPackUITests`, `ListDetailPurchaseScreenshotPackUITests`, `ListDetailStatesScreenshotPackUITests` (base `ListDetailScreenshotPackCase`); selected in `Screenshots.xctestplan`, skipped in `Full.xctestplan`. `confirmInFlight` is best effort (the mock answers at once, the shot may already show the toast).
- Harness fix: `-uiTestDynamicType` is a `.dynamicTypeSize` on the root view, which presented sheets do not inherit (the List actions title was 29 pt tall and its rows 42.25 pt at "accessibility5"; a harness gap, real users get system Dynamic Type in sheets). `UITestLaunch` and `ListDetailUITestCase.launchWithSystemSize` now pass `-UIPreferredContentSizeCategoryName UICTContentSizeCategoryAccessibilityXXXL` for the new classes and the three packs; the Dashboard classes keep `-uiTestDynamicType` (not re-run). The earlier non-strict `XCTExpectFailure` (it passed either way, so it was not an assertion) is gone: the large-text menu test now asserts the title frame is taller than 45 pt and each row is hittable, at least 44 pt, inside the screen width and not clipped.
- Docs: `Docs/process/ui-test-conventions.md` (fixtures rows, the LST-1 to LST-24 matrix, the gaps table, packs, the harness note), `Docs/backlog.md` (B-8 E2E lane, B-9 session-end teardown), `Docs/design/ios-spec-02-list-detail.md` (the priority map is now the decided 1 to 3 High, 4 to 6 Medium, 7 to 10 Low; section 12 item 4 closed).

## Matrix: LST-1 to LST-24 and the logged gaps

| ID | Covered by |
|---|---|
| 1 | `ListDetailStatesUITests/testLST1_shopper_groupsInOrderAndTheRule10SentenceNamesTheTopOpenItem` (plus the older `ListDetailBodyUITests` and `ListDetailScreenUITests` tests) |
| 2 | `ListDetailStatesUITests/testLST2_nearLimit_sentenceChipAndSpentCellWarn` |
| 3 | `ListDetailStatesUITests/testLST3_over_sentenceChipAndOverByCellOnTheWiredScreen` |
| 4 | `testLST4_done_allBoughtChipNoOpenGroupNoBuy` |
| 5 | `testLST5_coOwner_metaLineSaysOwnedByTheOwner` plus the Members sheet tests |
| 6 | `testLST6_member_plusSaysAddASurpriseGift` |
| 7 | existing recipient tests (`ListDetailBodyUITests`, `ListDetailScreenUITests`) |
| 8 | `testLST8_viewer_followingSentenceFlatItemsNoPlus` |
| 9 | `testLST9_archived_chipNoPlusNoBuyNoLimitStateNoRestore` |
| 10, 11 | `testLST10_emptyCanAdd_cardAndAddTheFirstItem`, `testLST11_emptyRecipient_startYourListSentenceAndCard` |
| 12 | `testLST12_everyStateHasItsWordsAndTheBuyButtonsFollowThem` |
| 13 | existing `testStaleBanner_failedRefreshShowsItAndRetryClearsIt` |
| 14 | `testLST14_loading_skeletonWithABusyLabelThenContent` (`dashSlowLoad`, "Loading list") |
| 15 | `ListDetailItemViewUITests/testItemView_compactThenGalleryKeepEveryRowAndTheScrollPosition` (the gallery is a lazy grid: asserts some card exists and is hittable, not specific ids) plus the persistence test |
| 16, 17, 18 | `ListDetailPurchaseUITests`, `ListDetailPurchasePathsUITests` (scroll kept after recording, Try Again from the sheet banner, total-level warning, lost response: banner actions, Check Item, Record Again) |
| 19 | `ListDetailPersonasUITests/testLST19_coOwner_menuRowsFollowItsFlagsEditMembersArchiveNoLeave` plus the owner, member and viewer tests |
| 20 | existing archive tests |
| 21 | `ListDetailPrivacyUITests`: full accessibility-tree scans for recipient, viewer and blind co-owner (no state, spend, who-bought or surprise text, no `.buy`, no `list.stat.*`, no surprise group) plus a positive control proving the scan can find them on a sighted list |
| 22 | `testLST22_priority_wordsAndOrderHighFirstThenByName` (production map 1 to 3, 4 to 6, 7 to 10) |
| 23 | `ListDetailLargeTextUITests` (accessibility5 light and dark: header, menu, switches, Buy, accessibility audit) |
| 24 | `testLST24_olderYear_noLimitStateAndTheSpendWithoutALimit` ("Spent, $300.00 on this list") |

Logged gaps: Try Again from the in-sheet banner (`ListDetailFailuresUITests/testMembers_tryAgainInTheSheetBannerRetriesTheFailedRemove`), failed co-owner removal, failed Archive, failed Leave (same class), roster with the signed-in user and the co-owner `isMe` rule (`ListDetailPersonasUITests`), lost-response purchase, total-level warning, 404 item gone (the mock does not remove the item, so only a silent close with no toast, no banner and no server-error text is asserted), scroll kept after recording (`ListDetailPurchasePathsUITests`). NOT covered: session end tearing down open sheets (no mock hook can end a session while a sheet is open; needs a test-only launch hook: backlog B-9).

## Commands and raw output

`scripts/build.sh`: `** BUILD SUCCEEDED **`. `scripts/test.sh` (final unit run before the harness follow-up): `tests: 6667 passed, 0 failed, 0 skipped` (16 new unit tests: 15 in `ListScenarioFixtureTests`, one plan-scan test; the first run had 1 failure, a test bug, fixed). `scripts/verify.sh`: `=== verify: OK ===` (225 s), run before the harness follow-up; `scripts/test.sh` and `verify.sh` were not re-run by the implementer after the follow-up (UI-test code, docs and backlog only); see the Orchestrator run below.

UI runs: about 24 `--only` runs by the implementer, listed in its report (per class 13 of 14 first, then all pass in at least one run). Whole-plan Full, once at hand-back, 3 workers: `134 passed, 2 failed, 2 skipped (140 tests), 1017 s`. Failures: `ListDetailStatesUITests/testLST10_emptyCanAdd_cardAndAddTheFirstItem` ("the list detail screen did not appear"; first test on its clone; passes when not first) and `DashboardScrollKeptUITests/testDSH12_scrollPositionIsKeptWhenTheDensityChanges` (an existing test not on the known-red list: "the page did not scroll; the test would be vacuous"). The Orchestrator re-ran the second alone (failed, same message, 78 s) and after a primer test on one worker (it passed, 81 s; only the primer failed): it is the first-test-per-clone family, not caused by this story's fixtures (one run's evidence, not proof). The two known-red tests (`DashboardDensityUITests/testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity`, `DashboardStateUITests/testDSH11_loading_skeletonThenContent`) did not fail this time; that does not make Full green. After the harness follow-up: `--only ListDetailLargeTextUITests --workers 1` after a primer: 7 passed, 0 failed, 184 s. The Screenshots plan was never run, not even with `--only`.

## First-test-per-clone (backlog B-5, B-5b)

On this branch the first test that opens a list on each simulator clone lost its tap almost deterministically ("the list detail screen did not appear"): at 3 workers each clone lost its first list-opening test; at 1 worker the first test lost it, even when a passing test was run alone; with any earlier test on the clone (an ArchivedLists "primer") the new tests passed. A frame dump showed the card on screen and the Dashboard still showing; a `scrollIntoView` precaution (wait until the Dashboard scroll stops) did not change it. No dismissal trick was added. Smoke at `--workers 1` also failed twice with "Failed to synthesize event: Neither element nor any descendant has keyboard focus" and passed in other runs, so `scripts/verify.sh` can flake in its Smoke step.

## Existing tests edited

`MockFixtureTests/caseCount` and `DashboardFixtureLaunchTests/caseCount` (23 to 26, plus a check that the three new names exist); `ListDetailViewsSourceScanTests` gained `everyPackIsPinnedToTheScreenshotsPlan` (every `*ScreenshotPackUITests.swift` must be selected in Screenshots, skipped in Full and absent from Smoke, Dashboard and E2E; the existing `plans` test is unchanged). No other existing test was edited; page objects and identifiers were only extended.

## Deviations and process misses

- `MockBudgetStore.swift` is outside the Gate 1 file list (ratified, see above).
- The implementer used `cd` twice, `for` loops in grep commands, the `CT_SIM_LOCK_WAIT` env prefix and one denied `rm -rf`; one Full run was started while earlier work was queued on the simulator lock (its runner error is the "two runs at once" signature; the rerun worked). Verification used an ArchivedLists "primer" test only as a test-selection order, not as part of any test.
- `ListDetailLargeTextUITests` passes only when not first on a clone (same B-5 family).
- LST-22 asserts the decided priority map (1 to 3, 4 to 6, 7 to 10), not the old provisional spec text (now corrected in the repo spec).
- `Package.resolved` shows an Xcode re-resolve and is not in the commit.

## Not done or partial

- The three screenshot packs were compiled but never run; whether sheets now render large at accessibility5 in the pack shots is unverified (the system size argument was measured only through the large-text test).
- E2E lane (LST-1, 7, 8, 16 lane B; personas Hank, Gina, Ivan, Dana, Mia, Carl, Jane, G5): deferred to B-8 (needs the local E2E instance and `E2E_REGISTRATION_CODE`).
- Session-end teardown of open sheets (B-9).
- `mock-list-coowner`'s co-owner id is `mock-user-me`, not the signed-in `mock-test`, so "Owned by NAME" never shows for it in the UI lane; the meta line is pinned on the new `mock-list-roster-co` instead.
- A tap during Dashboard deceleration does nothing (13 lists): the `scrollIntoView` helper polls state until the frame repeats.
- The result of one queued Smoke run was never seen.
