# POLISH1-4 layout polish (B4, B5, B6, B7, B11)

Date: 2026-12-04. Solo mode, branch `feat/polish-dsh1-lst1`, not committed (the Orchestrator commits). No contract, API or capability-flag change.

## What changed

| Item | Change |
|---|---|
| B4 | `AppSize.roundButtonMax = 56` and the pure clamp `AppSize.roundButtonSize(scaled:)` (`DesignSystem/Spacing/AppRadius.swift`). `CircleIconButton` and `ListItemBuyButton` keep their `@ScaledMetric` and draw `AppSize.roundButtonSize(scaled:)`. |
| B5 | `ListDetailHeaderLayout.avatarAlignment = .top`; `ListDetailHeaderView.titleBlock` uses it for the side-by-side layout (was `.center`). The tile top equals the title block top, which is the top of the first title line (no leading offset in the title text frame). Stacked layout at accessibility sizes is unchanged. `DashboardDenseEntryView` untouched. |
| B6 | `GalleryLayout.rows(of:columnCount:)` chunks cards into `GalleryRow` values (id = first card id, `emptySlots` pads the last row). `ListDetailGroupsView` draws a `LazyVStack` of rows, each an `HStack(alignment: .top)`; `ListDetailGalleryCardView` takes `maxHeight: .infinity` before `.appCard()`, so cards in a row share the tallest height. One column at accessibility sizes is unchanged (`columnCount`). `GalleryLayout.columns` is kept (still used by the preview grid and the UI-test component gallery). |
| B7 | `NonBreakingText.joinedWithDots(_:)` puts U+00A0 before each "·" and an ordinary space after it. Used by `ListDetailMetaLine` (`display`; `plain` is still `spoken(display)`) and by the new `ListDetailRowLayout.displayDetailText`, which `ListItemMetaLine` now draws. `detailText`, `ListDetailRowDescription.metaLine` and the accessibility labels keep ordinary spaces. |
| B11 | `TagTone.borderPair` (token `.border`, for `.neutral` only; nil for quiet, calm, warn, alert), `TagTone.borderColor`, `TagTone.borderWidth` (1). `Tag` strokes it with `strokeBorder` inside the same radius. Fill (secondary background) and words (`text`) were already right. |

Orchestrator rejection and fix (B11): my first version also gave `.quiet` (Viewer, Co-owner, Shared with N, Not shared yet, also on Dashboard cards) a border. Design language 5.5 and the polish list name only Neutral and Archived, and `.quiet` is out of Gate 1 scope. Fixed: `TagTone.borderPair` returns a border for `.neutral` only (Archived is neutral); `.quiet`, calm, warn and alert return nil. `TagBorderTests` now pins neutral has the border and quiet and the tinted tones do not. The test change and the production change were made together in this fix pass (no separate red run).

## Files changed

Production: `DesignSystem/Spacing/AppRadius.swift`, `DesignSystem/Components/CircleIconButton.swift`, `DesignSystem/Components/NonBreakingText.swift`, `DesignSystem/Components/Tag.swift`, `DesignSystem/Colors/MetricColor.swift`, `Features/Lists/Components/ListItemBuyButton.swift`, `ListDetailHeaderView.swift`, `ListDetailGroupsView.swift`, `ListDetailGalleryCardView.swift`, `ListItemRowParts.swift`, `Features/Lists/ViewState/GalleryLayout.swift`, `ListDetailHeaderLayout.swift`, `ListDetailRowLayout.swift`, `ListDetailScreenContent.swift`.

Tests (new): `ChristmasTrackerTests/DesignSystem/RoundButtonCapTests.swift`, `TagBorderTests.swift`, `ChristmasTrackerTests/Features/Lists/GalleryRowsTests.swift`, `ListDetailHeaderAlignmentTests.swift`, `ListDetailMetaSeparatorTests.swift`.
Tests (edited): `ListDetailViewsSourceScanTests.swift` (groups scan now expects `GalleryLayout.rows` and `LazyVStack` instead of `GalleryLayout.columns` and `LazyVGrid`), `ChristmasTrackerUITests/ListDetailLargeTextUITests.swift` (new `assertRoundCap`: the header buttons and the Buy button are at most 56pt at accessibility 5). `AppSizeTokenTests` and `TagRadiusAndContrastTests` needed no change (they did not assume bigger sizes or no border).

## Test-first: red run (attempt 0)

Tests written first; `scripts/test.sh` before any production edit:

```
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
WARNING: no tests ran
```

`scripts/test.sh` prints no compiler errors, so they were read from the result bundle (`xcrun xcresulttool get build-results --path /tmp/ct-results-1796443457.xcresult`): "Testing cancelled because the build failed", 31 Swift Compiler Errors, every one a missing member, for example:

```
Type 'AppSize' has no member 'roundButtonMax'
Type 'AppSize' has no member 'roundButtonSize'
Type 'GalleryLayout' has no member 'rows'
Type 'NonBreakingText' has no member 'joinedWithDots'
Value of type 'ListDetailRowLayout' has no member 'displayDetailText'
Type 'ListDetailHeaderLayout' has no member 'avatarAlignment'
Value of type 'TagTone' has no member 'borderPair'
Type 'TagTone' has no member 'borderWidth'
```

That is the right reason (the new interface does not exist yet). The one edited scan test and the UI test change are red-by-expectation only and were not separately run before the change.

## Implementation attempts

- Attempt 1: `scripts/test.sh` failed to build. Error signature: `Main actor-isolated default value in a nonisolated context` at `MetricColor.swift:78` (`static let borderWidth = AppCardStyle.borderWidth` in a nonisolated enum). Fix: `static let borderWidth: CGFloat = 1`; the test still pins equality with `AppCardStyle.borderWidth`.
- Attempt 2: green.

```
scripts/test.sh
--- xcodebuild exit status: 0 ---
--- tests: 6727 passed, 0 failed, 0 skipped ---
--- test run: 152s of test execution ---
--- result bundle: /tmp/ct-results-1796443580.xcresult ---
```

`scripts/build.sh` earlier in the session: `** BUILD SUCCEEDED **` (before the edits).

## UI tests run

Only the two classes that exercise the touched views, not the whole plan:

```
scripts/ui-test.sh Full --only ListDetailLargeTextUITests --only ListDetailItemViewUITests --workers 1
run 1: pass, 7 passed, 0 failed, 0 skipped, 168s, exit 0
  ListDetailLargeTextUITests (6 tests), ListDetailItemViewUITests (1 test)
--- overall: pass ---
```

No Save Password failure occurred in this run. `ListDetailBodyUITests` was not touched and not run. The Smoke plan ran as part of `verify.sh`.

## Re-run after the B11 fix

```
scripts/test.sh
--- xcodebuild exit status: 0 ---
--- tests: 6727 passed, 0 failed, 0 skipped ---
--- result bundle: /tmp/ct-results-1796444261.xcresult ---
```

The full unit suite ran (it includes `TagBorderTests`, `TagRadiusAndContrastTests`, `ThemeTokenTableTests`). The UI classes were not re-run: B11 does not affect them.

## verify.sh raw summary (after the fix)

```
=== verify: step timings ===
   0s  derived spec
  10s  build
  14s  configuration check
 118s  unit tests
  59s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 228s  total
=== verify: OK ===
```

## Deviations

- B6 replaced the `LazyVGrid` by a `LazyVStack` of `HStack` rows rather than a custom `Layout`; this is the least invasive way to equalise heights. Laziness is per row, not per card. The existing `ListDetailViewsSourceScanTests.groupsStructure` was updated to match.
- `ListDetailGalleryCardView`'s `maxHeight: .infinity` also applies to the two other places that still draw cards in a `LazyVGrid` (its own `#Preview` grid and the UI-test-only `ListDetailComponentGallery`). Not visually checked there.

## Not done or partial

- Screenshot sanity check: not performed (no simulator with the app running was used for a capture). The visual results of B4, B5, B6, B7 and B11 are therefore pinned by unit tests and by the UI size assertion only, not eyeballed. In particular nothing asserts at runtime that equal gallery card heights, the avatar top alignment or the line-wrap of the "·" look right; that is for the Screenshots plan review.
- No UI assertion was added for B6 (equal card heights): a stable cheap one was not found (the Gallery is lazy, only nearby cards exist).
- Only two UI classes were run, not the full `Full` plan.
- The Dashboard's own meta lines and `DashboardDenseEntryView` were left alone as instructed; the "·" fix covers List detail only.
