# POLISH5-3: own-list tile lift (F7), Rows tag tone tile (Q4), primary button padding (R11)

Branch `feat/polish5-list-detail-polish`. Solo mode. Not committed (the orchestrator commits).

## What changed

- F7: `ThemeTint.ownTileDark = 0.24` (`DesignSystem/Colors/ThemeColorPair.swift`) and `AvatarTileStyle.tileFillPair` (`PersonHue.swift`): the own-list tile fill is the 24% tint in dark, the 16% tint in light; person tiles unchanged. `AvatarTile` draws with `tileFillPair`. `tintPair` is untouched, so the priority bars' empty segments (`PriorityBarsState.emptyPair`) do not change. The lift applies to every own-style tile (list detail header, empty card, Dashboard own list), not only the gift tile.
- Q4: new pure `TagTileColors` (`DesignSystem/Colors/TagTileColors.swift`): warn gives the warn tag fill with the `textPrimary` icon (dark on light); alert gives the cranberry tint with the `accent` icon. Other tones return nil. `AvatarTile` takes an optional `tagColors`; `DashboardDenseEntryView` passes it in Rows when a tag icon replaces the initial.
- R11: new pure `PrimaryButtonSizing.rule(isAccessibilitySize:)` and `PrimaryButtonLabelTable.largeTextVerticalPadding = 14` (`AppButtonSpec.swift`). `PrimaryButtonStyle` reads `dynamicTypeSize`, adds `.multilineTextAlignment(.center)`, vertical padding (14 at accessibility sizes, 0 otherwise) and the 44 minimum height. Normal-size appearance is unchanged (0 padding, same min height). `CranberryConfirmStyle` is not changed (not the primary style).

## Tests

- Unit (new): `TagTileColorsTests`, `PrimaryButtonSizingTests`; `AvatarTileStateTests` gained two tests (lifted dark fill, person fill unchanged). The existing `ownTile` test (tintPair 16%) still passes because `tintPair` is unchanged.
- UI (new, mock lane): `ListDetailPrimaryButtonLargeTextUITests` at accessibility 5 on the Record purchase sheet.

Commands and raw output:

```
scripts/test.sh ChristmasTrackerTests/PrimaryButtonSizingTests ... (before implementation)
Value of type 'AvatarTileStyle' has no member 'tileFillPair'
Type 'ThemeTint' has no member 'ownTileDark'
** TEST FAILED **   (7 failures: compile errors, the types did not exist)

scripts/test.sh ChristmasTrackerTests/PrimaryButtonSizingTests ChristmasTrackerTests/TagTileColorsTests ChristmasTrackerTests/AvatarTileStateTests ChristmasTrackerTests/AppButtonStyleTests ChristmasTrackerTests/ButtonChromeScanTests
--- tests: 49 passed, 0 failed, 0 skipped ---

scripts/ui-test.sh Full --only ListDetailPrimaryButtonLargeTextUITests
run 1: pass, 1 passed, 0 failed, 0 skipped, 99s, exit 0
```

verify summary (raw):

```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: step timings ===
   0s  derived spec
  10s  build
  15s  configuration check
 128s  unit tests
  57s  ui smoke
   7s  TrackerAPI package tests
   0s  import audit
  12s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 237s  total
=== verify: OK ===
```

AppButtonStyleTests and ButtonChromeScanTests pass unchanged.

## Deviations

- Red first: the unit tests were run red (compile failure on the missing types) before implementing. The UI test was NOT run red against the old style before implementing. I instead proved it discriminates after the fact: with `largeTextVerticalPadding` temporarily set to 0 the first UI version (12pt threshold) still passed, which showed the threshold was too weak, so the threshold was recalibrated (below). The 24pt version was run green with 14 and not re-run red with 0.
- UI test measures pixels, not the label frame: a SwiftUI Button is one accessibility element (the button has no descendants; the only static text matching "Record purchase" was the sheet title), so the label has no frame of its own. The test reads the button's screenshot and finds the first and last pixel rows that differ from the fill. At accessibility 5 the glyphs sit about 13pt inside the label frame with no padding (measured 13.0 top, 12.7 bottom, button 125pt tall), so the brief's 12pt frame inset is asserted as a 24pt glyph inset. With 14pt padding the button is 153pt tall.
- Q4 scope: only warn and alert tags change the tile. Quiet (Viewer, Co-owner, Not shared yet, Shared with n), calm (All bought) and neutral (Archived) tags keep the person hue, because the spec defines tone tiles for warn and alert only. Say so if the brief meant a quiet fill for those.
- F7 lifts all own-style tiles in dark (24% instead of 16%), not only the gift tile in the empty card. Dark initial/icon on the lifted fill stays at or above 3:1 (asserted in a test).
- A `Thread.sleep(1.5)` settles the scroll in the UI test, as an explicit settle before the screenshot; no GCD used.

## Not done or partial

- No screenshot-pack capture for the lifted tile, the tone tile or the taller button (P5-4 owns the pack).
- The lifted dark tile contrast against the card surface is asserted only as "greater than before", not against a numeric target.
- No convention review or commit (Gate 2 and the orchestrator).
- The three uncommitted Docs/design files were not touched.
