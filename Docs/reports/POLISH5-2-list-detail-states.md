# POLISH5-2: group header wrapping, items-unavailable copy, Retry wording, Compact pill (F2, F3, F5, F6)

Solo story, branch `feat/polish5-list-detail-polish`. Not committed.

## What changed

- F2: `ListGroupHeaderState.displayText` now uses `NonBreakingText.joinedWithDots`, so "SURPRISES\u{00A0}· 3": the dot stays with the word before it and no line starts with "·". New `ListGroupHeaderLayout.stacksTile`: at accessibility sizes the icon tile sits above the label (`ListGroupHeader` uses an `AnyLayout`), so a long word keeps the full width and no longer splits mid-word. The VoiceOver label is unchanged.
- F3: `ListDetailItemsAvailability` loses `message` ("Pull down to try again."), gains `bannerText` and `bannerMessage(_:availability:)`. The text itself lives in `LoadFailurePolicy.itemsUnavailableText` ("Couldn't load the items."; the UX1a scan forbids that literal inside the Lists folder). `ListDetailBannersView` takes `itemsAvailability` and swaps only the stale-data text for it when unavailable; Retry and Dismiss and the identifiers are kept. The card shows its title only (the dead `cardMessage` constant and its if-let were removed in the fix pass).
- F5: `RecordPurchaseErrorPresentation` builds `[.retry, .dismiss]` (or `[.dismiss]`); both purchase views pass `onRetry`. New `InlineErrorBannerState.usingRetryWording()` is applied to the list detail's own action banner (`ListDetailView+Actions.hold`), and the Members sheet and `ListDetailBannersView` wire `onRetry`. The shared `.tryAgain` action and its title are unchanged, so the Children, Stats, Budgets, Create/Edit/Add forms and Purchase detail keep "Try Again".
- F6: `ListDetailRowLayout.pillPlacement` returns `.onMetaLine` for Compact at every size. The row's existing `ViewThatFits` wraps the pill below only when it does not fit (before, accessibility sizes were forced below).

Blind privacy unchanged (no pill, count or hint logic touched; blind kinds still return `.none`).

## Files

Production: `Features/Lists/ViewState/ListGroupHeaderState.swift`, `Features/Lists/Components/ListGroupHeader.swift`, `Features/Lists/ViewState/ListDetailItemsAvailability.swift`, `Features/Lists/Components/ListDetailItemsUnavailableCardView.swift`, `Features/Lists/Views/ListDetailBannersView.swift`, `Features/Lists/Views/ListDetailView.swift`, `Features/Lists/Views/ListDetailView+Actions.swift`, `Features/Lists/Views/ListMembersSheet.swift`, `Features/Lists/ViewState/ListDetailRowLayout.swift`, `Features/Shared/ErrorPolicy/LoadFailurePolicy.swift`, `Features/Purchases/ViewState/RecordPurchaseErrorPresentation.swift`, `Features/Purchases/Views/RecordPurchaseQuickSheet.swift`, `Features/Purchases/Views/RecordPurchaseView.swift`, `DesignSystem/Components/InlineErrorBannerState.swift`.

Tests: `ListGroupHeaderStateTests`, `ListDetailItemsAvailabilityTests`, `ListDetailRowLayoutTests`, `RecordPurchaseErrorPresentationTests`, `RecordPurchaseModelErrorTests`, `RecordPurchaseModelUnconfirmedTests`, `UnconfirmedPurchaseViewScanTests`, new `DesignSystem/InlineErrorBannerRetryWordingTests`; UI: `ListDetailScreenUITests` (new `testItemsLoadFailure_bannerSaysCouldntLoadTheItemsAndNothingSaysPullDown`), `ListDetailFailuresUITests`, `ListDetailPurchasePathsUITests`, pages `ListDetailScreen` (`actionRetry`, `oldTryAgain`) and `BuySheetScreen` (`retry`, `oldTryAgain`).

## Commands and raw output

Red first: after writing the tests, `scripts/test.sh ChristmasTrackerTests` gave

```
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
WARNING: no tests ran
```

(test target did not compile: `bannerText`, `bannerMessage`, `cardMessage`, `stacksTile`, `usingRetryWording` missing.) The UI tests were not run red.

Attempt 1 after implementing: one missing `import Foundation` in a test (compile). Attempt 2: 6810 passed, 1 failed, `UX1aErrorScanTests/noOwnErrorTile` (the literal "Couldn't load" in the Lists folder). Different signature; fixed by moving the text to `LoadFailurePolicy`. Attempt 3:

```
--- xcodebuild exit status: 0 ---
--- tests: 6811 passed, 0 failed, 0 skipped ---
```

UI (`scripts/ui-test.sh Full --only ListDetailScreenUITests --only ListDetailFailuresUITests --only ListDetailPurchasePathsUITests`):

```
run 1: pass, 24 passed, 0 failed, 0 skipped, 258s, exit 0
--- overall: pass ---
```

`scripts/verify.sh` raw summary:

```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
   0s  derived spec
  12s  build
  16s  configuration check
 131s  unit tests
  57s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 243s  total
=== verify: OK ===
```

## Deviations

- F5 went one step past the purchase banner: the list detail's own action banner (failed Archive, Leave, member and co-owner removal) now says "Retry" too, per Gate 1 criterion 5 ("no Try Again in the list detail path"). UI test properties renamed (`tryAgain` to `actionRetry` or `retry`).
- The Children screen's wording was not changed. The Create/Edit/Add list forms still say "Try Again" (not list detail; they share `MutationBanner`, left alone).
- F2 relies on stacking the tile at accessibility sizes for the mid-word fix; the non-breaking dot is the unit-tested part. `displayText` now contains U+00A0 (tests compare via `NonBreakingText.spoken` where they want plain spaces).
- No UI test asserts group header wrapping or the Compact pill position (layout-only; no pure measure of fit). The F3 UI test uses the existing `listItemsError` fixture.

## Not done or partial

- Not verified visually: no screenshots taken for F2 at accessibility 5 or F6 Compact at accessibility sizes (P5-4 screenshot pack should capture them). If "SURPRISES" still breaks at accessibility 5, the label needs a further fix.
- The UI tests were not run red before implementing.
- No commit made (as instructed).

## Gate 2 fix pass (convention-reviewer finding 1, optional 2)

Finding 1: the non-stale branch of `ListDetailBannersView` (server, forbidden, mixed-category second banner) still rendered "Try Again" through `LoadBannerPresentation`. New pure type `Features/Lists/ViewState/ListDetailLoadBannerPresentation.swift` (`isStale`, `state(for:availability:)`): the stale banner as before, every other banner is `LoadBannerPresentation.state(for:).usingRetryWording()`. The view now uses it for both branches and passes `onRetry`. `LoadBannerPresentation` is unchanged (a test pins that it still gives `[.tryAgain, .dismiss]`), so Stats, PurchaseHistory, Items and Children keep "Try Again".

Optional 2 done: `ListDetailItemsAvailability.cardMessage`, the if-let in `ListDetailItemsUnavailableCardView` and its assertion in `ListDetailItemsAvailabilityTests` are gone.

Red first: new `ChristmasTrackerTests/Features/Lists/ListDetailLoadBannerPresentationTests.swift` written before the type existed:

```
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
WARNING: no tests ran
```

After the fix:

```
--- xcodebuild exit status: 0 ---
--- tests: 6815 passed, 0 failed, 0 skipped ---
```

`scripts/verify.sh`:

```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
   1s  derived spec
  10s  build
  15s  configuration check
 117s  unit tests
  58s  ui smoke
   5s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   1s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 228s  total
=== verify: OK ===
```

Not done: the list detail UI classes were not re-run after the fix pass (only the unit tests and the verify smoke); the changed non-stale banner has no UI fixture asserting it.
