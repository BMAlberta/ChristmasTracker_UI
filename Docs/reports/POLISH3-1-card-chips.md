# POLISH3-1: Dashboard card chips at accessibility sizes (R7)

Commit `a42ff6c` on `feat/polish3-a11y-chips-cost`. Full pipeline: test-writer, implementer, convention-reviewer, acceptance-reviewer (approved, no rejection).

## What changed

- New pure type `DashboardCardChipPlacement` (`Features/Dashboard/ViewState/`): `.trailing` or `.stacked`, `init(isAccessibilitySize:)`, same pattern as `RecordSheetButtonPlacement`.
- `DashboardCardView.swift` (Detailed card only) reads it. `.trailing` is the old layout unchanged (chip overlay top right plus the hidden width-reserving `Tag` copy in the header). `.stacked`: the header is a VStack, the avatar row (avatar, name, list title) takes the full width, the chip sits below it at the leading edge. The hidden width-reserving copy is not drawn in stacked mode. The real chip is still drawn once, as a separate element with the same identifier `dashboard.tag.<id>`.
- Compact and Rows are untouched.

Every chip goes through the same path (`entry.tag` rendered by `Tag(state:)`), so all are stacked: Over by $X (`.overBy`), Near limit (`.nearLimit`), Co-owner (`.coOwner`), Viewer (`.viewer`), Not shared yet (`.notSharedYet`), Shared with N (`.sharedWith`). `TagState` also defines `.archived` and `.allBought`; `DashboardContent` does not set them on a card entry (found by reading, not exhaustively traced).

## Tests

- Unit: `DashboardCardChipPlacementTests` (normal is trailing, accessibility is stacked, the two differ).
- Scan: `DashboardCardChipPlacementScanTests` (view reads `dynamicTypeSize`, `isAccessibilitySize`, `DashboardCardChipPlacement(isAccessibilitySize:`, uses both cases, keeps `dashboard.tag`).
- UI, in `DashboardAccessibilityUITests` (an existing class, because `Dashboard.xctestplan` lists classes by name): `testPOLISH3_1_nearLimitChipIsBelowTheNameAtAccessibility5Light`, `...Dark`, `testPOLISH3_1_overChipIsBelowTheNameAtAccessibility5`, and `testPOLISH3_1_normalSizeChipStaysTopRight` (guard).
- Red check: with the unit file set aside, the new accessibility 5 tests failed on the old layout (`chip minY - card minY` was 12.0, needed at least 76.7) and the normal-size guard passed.

Identifier correction: the prompt says `dash.tag.<listId>`; the real identifier is `dashboard.tag.<id>`. Unchanged.

## Commands and raw output (implementer runs, unchanged code afterwards)

```
scripts/build.sh                     ** BUILD SUCCEEDED **
scripts/ui-test.sh Dashboard --only DashboardAccessibilityUITests --only DashboardDensityUITests
  run 1: pass, 11 passed, 0 failed, 0 skipped, 176s, exit 0
  --- overall: pass ---
scripts/verify.sh                    === verify: OK ===   (267 s total)
```

## Tool status

Tools were as expected. Not run: the E2E lane and the whole Screenshots plan (as instructed).

## Deviations

- **Harness limit, as the prompt allows.** The card is one accessibility element and its drawn text is hidden, so the name and list title frames cannot be queried. The assertions are the closest available: the chip's `minY` is at least one chip height below the card top (a trailing chip sits about 12 pt below it), the chip's `minX` is in the left half, the chip stays inside the card, and the card is at least half the screen wide. "Name width at least half the card" is therefore not asserted directly. It was checked by eye in the screenshot (below).
- **Accessibility of the chip.** The prompt says the chip stays part of the card's one VoiceOver element. In the existing code the chip was already a separate sibling element with `dashboard.tag.<id>` (not in the card label); the stacked chip keeps exactly that, drawn through an overlay preference. The acceptance reviewer read it against spec 5.1 and accepted it. Not verified with VoiceOver.
- Chip placed under the whole avatar row at the card's leading edge, not in the text column, so it stays in the left half at accessibility sizes.

## Not done or partial

- Not seen by eye: the `dashOver` frames, the Compact and Rows accessibility 5 frames (I opened none of them), and any VoiceOver check.
- The dashboard packs produce accessibility 5 frames in light only, so there is no "accessibility 5 dark" Dashboard frame to look at. The dark UI test (`...Dark`) does run in the simulator.
- Only reading: the claim that `.archived` and `.allBought` never reach a card.

## Screenshots opened (zip `build/polish3-shots.zip`, folder `dashboard-near/`)

- `dashNear-accessibility5-detailed-lower` (manifest entry): the card shows the avatar with "Tommy D." and "Tommy's Wishes" beside it using the full remaining width, and the "Near limit" chip below them at the leading edge. The name no longer wraps letter by letter.
- `dashNear-accessibility5-detailed` (the page header at the top): not the card; opened, no card visible.
- `dashNear-dark-detailed` (normal size, dark): chip still top right of the card.
