# POLISH1-3: copy, glyphs and guard tests (B1, B12, B9, B10, B8, B13)

Branch `feat/polish-dsh1-lst1`. Solo. Not committed (the Orchestrator commits).

## What changed

- B1 Archive copy. `ListDestructiveCopy.archive(listName:recipientName:)` now builds "NAME's list becomes read-only. Items stay, and purchases already recorded still count toward your spend and budget. This can't be undone." NAME is the recipient's display name (`detail.recipient.displayName`, the same source the header sentence uses); the title still names the list. The call site in `ListDetailView+Sheets.swift` passes both. The preview copy in `DestructiveConfirmationSheet.swift` is updated to the same text (it is a `#Preview` string only; the sheet takes its message from the caller). Leave copy unchanged and pinned by an exact-string test. "What is already on it stays." no longer appears in app code or tests.
- B12 `ListDetailSentence` rule 8: one item reads "The only item on NAME's list is covered."; otherwise unchanged.
- B9 `ListItemViewMode.switchOptions`: Detailed uses `AppIcons.viewDetailed` (rectangle.grid.1x2); Compact `viewRows` (list.bullet), Gallery `gallery` (square.grid.2x2). Dashboard switch and `AppIcons` values untouched.
- B10 guard: `ViewModePartsSourceScanTests.skeletonHasNoStatCells` (skeleton and skeleton spec reference no stat cell view or `list.stat`), plus `detail.statCells.count == 0` while `list.loading` shows in `ListDetailStatesUITests.testLST14`.
- B8 and B13: already pinned, no test added, no production change. B8: `ItemPartsTokenTests.groupTileRadius` asserts `AppRadius.groupTile == 8`. B13: `ListMembersSheetContentTests` (lines ~147-190, 207-230) already pins "Remove NAME" on member rows, "Remove NAME as co-owner" on the co-owner row for the owner, none and the owner-only note for a co-owner viewer, and none on the current user's own row.

Files (production): `Features/Lists/ViewState/ListDestructiveCopy.swift`, `Features/Lists/Views/ListDetailView+Sheets.swift`, `DesignSystem/Components/DestructiveConfirmationSheet.swift`, `Features/Lists/ViewState/ListDetailSentence.swift`, `Features/Lists/ViewState/ListItemViewMode.swift`.
Files (tests): `ListArchiveConfirmationTests`, `ListDestructiveCopyTests`, `MemberConfirmationTests`, `ListDetailSentenceTests`, `ViewModeSwitchOptionsTests`, `ViewModePartsSourceScanTests` (unit); `ListDetailSheetsUITests` (archive assertion now "read-only" and "can't be undone"), `ListDetailStatesUITests` (loading stat assertion).
Checked, no change needed: `AppIconsTests`, `AppIconsListDetailTests` (constants unchanged), `ListArchiveScanTests` and `ListDetailViewWiringScanTests` (they match `archive(listName:` only as a prefix).

## Commands and raw output

`scripts/build.sh`: `** BUILD SUCCEEDED **`

First targeted unit run (6 classes): `tests: 75 passed, 2 failed`. Failures were test-side only: `ListDestructiveCopyTests/archiveMessageNoContradiction` (banned substring "undo" matches "undone"; narrowed to "you can undo") and my new `skeletonHasNoStatCells` (matched "stat" inside `static`; narrowed to "statcell"/"statrow"). Second run:

```
--- xcodebuild exit status: 0 ---
--- tests: 77 passed, 0 failed, 0 skipped ---
```

UI, only what was touched: `scripts/ui-test.sh Full --only ListDetailSheetsUITests/testArchive_confirmationNamesTheListAndSaysItCannotBeRestored_cancelChangesNothing --only ListDetailStatesUITests/testLST14_loading_skeletonWithABusyLabelThenContent`

```
run 1: pass, 2 passed, 0 failed, 0 skipped, 77s, exit 0
--- overall: pass ---
```

`scripts/verify.sh` summary:

```
--- tests: 6702 passed, 0 failed, 0 skipped ---
run 1: pass, 1 passed, 0 failed, 0 skipped, 67s (Smoke)
=== verify: OK ===
```

## Deviations

- Test-first was not followed strictly: I edited the tests and then the production code before running anything, so there is no recorded red run for B1, B12, B9. The first run after both edits had only the two test-side failures above.
- `archive(listName:)` gained a `recipientName:` parameter (signature change on an existing view-state helper, no new protocol). The brief said "use the same name source the confirmation already has", but the confirmation only had the list name, and "NAME's list" with a list name reads "Tommy's Wishes's list". I used the recipient display name, matching the header sentence.
- The UI test method name `testArchive_confirmationNamesTheListAndSaysItCannotBeRestored...` is unchanged although it now asserts "can't be undone" (kept to avoid churn in the plan filters).

## Not done or partial

- No new tests for B8 and B13 (already covered, see above).
- The two UI tests were run singly, not the full classes. No screenshot was taken for the glyph change (not performed).
- `Docs/design` and the epic docs were not touched.
