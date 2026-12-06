# POLISH6-2: F10, F11, F12

Solo story on `feat/polish6-list-detail-dashboard-polish`, after P6-1 (`f242884`).

## What changed

- F10: `ListGroupHeaderLayout.tileSide(scaled:)` caps the icon tile at the new token `AppSize.groupTileMax` (44pt). `ListGroupHeader` uses it. Normal sizes stay 24pt with the 8pt `AppRadius.groupTile`. The tile still sits above the label at accessibility sizes (F2 behaviour is unchanged: no mid-word break, the count stays with the word). The tile has its own identifier `list.group.<kind>.tile` (`ListGroupHeaderState.tileIdentifier`). The heading is now an `.accessibilityElement(children: .contain)` container with the same label, header trait and identifier. The words are hidden from the tree and the container speaks the whole label. The tile frame needs this because `.ignore` hid every child.
- F11: `MemberSheetRow.person` uses `HStack(alignment: .top)` at accessibility sizes (`.center` at normal sizes, unchanged). The avatar carries the identifier `members.avatar` through a clear overlay, so its frame is readable while it stays hidden from VoiceOver.
- F12: no production change. See Deviations.
- Tests: unit `tileSideIsCapped` and `tileIdentifier` (ListGroupHeaderStateTests). UI tests: `testPOLISH6_2_accessibility5_groupIconTileIsAtMost44pt`, `testMembers_accessibility5_avatarTopAlignsWithTheNameBlock`, `testPOLISH6_2_accessibility5_emptyAndTypedCostRowHaveTheLabelAboveAFullWidthField`. The default-size cost-row test (`testPOLISH3_2_defaultSize_labelAndFieldShareOneLine`) no longer uses the midY check: it asserts that the label ends before the field starts and that their vertical bands overlap.

## Files

- ChristmasTracker/ChristmasTracker/DesignSystem/Spacing/AppRadius.swift (AppSize.groupTileMax)
- ChristmasTracker/ChristmasTracker/Features/Lists/Components/ListGroupHeader.swift
- ChristmasTracker/ChristmasTracker/Features/Lists/ViewState/ListGroupHeaderState.swift
- ChristmasTracker/ChristmasTracker/Features/Lists/Views/ListMembersSheet.swift
- ChristmasTracker/ChristmasTrackerTests/Features/Lists/ListGroupHeaderStateTests.swift
- ChristmasTracker/ChristmasTrackerUITests/UITestIdentifiers.swift
- ChristmasTracker/ChristmasTrackerUITests/ListDetailLargeTextUITests.swift
- ChristmasTracker/ChristmasTrackerUITests/ListDetailMembersLargeTextUITests.swift
- ChristmasTracker/ChristmasTrackerUITests/ListDetailPurchaseLargeTextUITests.swift

## Commands and raw output

```
scripts/test.sh ChristmasTrackerTests/ListGroupHeaderStateTests
--- xcodebuild exit status: 0 ---
--- tests: 13 passed, 0 failed, 0 skipped ---

scripts/ui-test.sh Full --only <F12 test> --only ListDetailMembersLargeTextUITests --only <F10 test>
run 1: pass, 5 passed, 0 failed, 0 skipped, 149s, exit 0

scripts/ui-test.sh Full --only ListDetailPurchaseLargeTextUITests --only ListDetailScreenUITests --only ListDetailStatesUITests --only ListDetailLargeTextUITests --only ListDetailSheetsUITests
run 1: pass, 59 passed, 0 failed, 0 skipped, 489s, exit 0

scripts/verify.sh
   0s  derived spec
  13s  build
  16s  configuration check
 132s  unit tests
  60s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 248s  total
=== verify: OK ===
```

## Deviations

- Red-first: the F10 unit test was written before `tileSide` existed (it did not compile until the rule was added). The F10 and F11 UI tests needed the new identifiers, so before the change they could only fail by missing element. I did not run them red separately.
- F11 fixture: no new member was added (`MockListRepository` is outside the scoped list). The existing Casey Member row at accessibility 5 has a multi-line name block (name plus role). The test asserts the block is taller than the avatar by more than 20pt, so a centred avatar would fail the minY check. It does not assert exactly three lines.
- F12: the form already stacks the label above a full-width field at accessibility sizes (`RecordSheetCostRowPlacement.stacked` and `RecordPurchaseQuickForm`), and the new UI test passes in both the empty and the typed state without a production change. I could not reproduce "label beside the field, wrapped on two lines" in the empty state with the mock lane, and I did not run the Screenshots plan. The new test now guards the behaviour (label.maxY <= field.minY, field width >= 60% of the sheet). If the review frame still shows the old layout, the cause is outside this test's reach and needs the frame.
- The group header heading changed from `.ignore` to `.contain` with hidden words. The UI tests that read group headers all pass (ListDetailScreenUITests, ListDetailStatesUITests). VoiceOver behaviour is not checked by hand.

## Not done or partial

- Screenshots and visual sanity of the tile at accessibility 5 were not captured (the Screenshots plan is not to be run, and no booted app was screenshotted).
- F12 has no production fix, because the defect did not reproduce (see Deviations).
- The F11 test uses the existing two-line-plus name block, not a dedicated three-line fixture name.
