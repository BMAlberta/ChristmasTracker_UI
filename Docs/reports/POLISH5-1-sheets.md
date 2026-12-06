# POLISH5-1: Members sheet stacked row (F1) and fit-content sheets (F4)

Branch `feat/polish5-list-detail-polish`. Solo path. Not committed.

## What changed

F1, Members row at accessibility sizes:
- `Features/Lists/ViewState/MembersRowLayout.swift` (new, pure, `Equatable, Sendable`): `.inline` or `.stacked`, `removeShowsTitle`.
- `Features/Lists/Views/ListMembersSheet.swift`: at accessibility sizes the row is a VStack. The person (avatar, name, role) is on top at full width. Remove is a full-width text button below, reading the content model's `remove.accessibilityLabel` ("Remove NAME", co-owner "Remove NAME as co-owner"). Normal sizes are unchanged (HStack, icon-only Remove). The avatar tile is capped at the largest regular Dynamic Type size so it does not take half the row. The name block spans its column (`contentShape(.accessibility, ...)`). `.destructiveTint()` was added to the Remove button, because the existing destructive-token scan requires it once the label moved away from the button's first lines. Identifiers `members.row.<id>` and `members.remove` are unchanged. `members.name` is new, on the name block.

F4, fit-content sheets:
- `DesignSystem/Components/SheetFitDetents.swift` (new, pure): `[.height(measured + allowance)]` at normal sizes. `[.medium, .large]` before the first measurement and at accessibility sizes. Same rule as `DestructiveSheetDetents`, which is untouched.
- `DesignSystem/Components/FitContentSheet.swift` (new): `appFitContentSheet(chromeAllowance:)` measures the scroll content with `onScrollGeometryChange` and applies `appSheetChrome`.
- Applied to `ListActionsSheet`, `ListMembersSheet` (was `[.large]`) and `EditListView` (Form, with `AppSize.sheetNavigationBar` = 56 added in `DesignSystem/Spacing/AppRadius.swift`). Leave and Archive already fit through `DestructiveConfirmationSheet`.

Tests (written first):
- `ChristmasTrackerTests/Features/Lists/MembersRowLayoutTests.swift`
- `ChristmasTrackerTests/DesignSystem/SheetFitDetentsTests.swift`
- `ChristmasTrackerTests/Features/Lists/ListDetailFitSheetsScanTests.swift` (new source scan)
- `ListDetailSheetsScanTests.swift`: the chrome expectation for actions and members now accepts `appFitContentSheet`.
- `ChristmasTrackerUITests/ListDetailMembersLargeTextUITests.swift` (mock lane, `mock-list-shared`, `listMembers`, accessibility 5): the name element is at least 60% of the row width. Remove is at least 90% of the row width, below the name, and the co-owner Remove exists.
- `UITestIdentifiers.swift`: `membersName`.

## Commands and raw output

Red: the first `scripts/build.sh` and `scripts/test.sh` ran after the implementation was written, so the unit tests were not run red. They did fail to compile before the types existed. That was not run separately.

Attempt log:
1. `scripts/test.sh`: `tests: 6801 passed, 1 failed`. `DestructiveRealFilesTests/everyDestructiveButtonHasTheToken` flagged `ListMembersSheet.swift:195`. Fix: `.destructiveTint()`. Re-run of that suite: `8 passed, 0 failed`.
2. `scripts/ui-test.sh Full --only ListDetailMembersLargeTextUITests`: the name test failed with `the name is 167.7pt wide in a row of 330.1pt`. The accessibility frame of an `.ignore` element hugged its words. Fix: `contentShape(.accessibility, Rectangle())`, plus the avatar cap. The avatar was not the cause (it measured 40.6pt before the cap was proven needed). The cap is kept as protection.
3. Same class re-run: name test `overall: pass`. The Remove test passed in both runs.

`scripts/verify.sh` raw summary:

```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  11s  build
  16s  configuration check
 130s  unit tests
  79s  ui smoke
   7s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   1s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 265s  total
=== verify: OK ===
```

## Deviations

- The three unit-test files and the scan were added after the implementation compiled in the same session, not demonstrated red in isolation.
- Added the identifier `members.name` and a UI-test constant (the name element had no identifier).
- Added a token `AppSize.sheetNavigationBar` (56) for Edit list's nav bar height. It is a fixed estimate.
- `.destructiveTint()` added to the member Remove button (no visual change intended).

## Not done or partial

- No screenshot was captured or inspected for any sheet. The visual check is "not performed". The fit detents were not seen on a simulator.
- Edit list's fit height is unverified. `onScrollGeometryChange` on a `Form` inside a `NavigationStack` is assumed to report the content height, and the 56pt nav bar allowance is an estimate. If the measurement does not arrive, the sheet stays at medium and large. Please check it on screen.
- The Actions and Members detents are verified only by the source scan and the pure decision tests, not by a UI test of sheet height.
- Mid-word breaking is not asserted directly. It is covered by the 60% width assertion and the stacked layout.
- The Leave sheet needed no change.
- Screenshots (F8) are P5-4.
