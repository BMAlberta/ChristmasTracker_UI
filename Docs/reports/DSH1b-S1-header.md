# DSH1b-S1: header gradient, snowflake motif, on-primary token

Branch feat/dsh1b-dashboard-followups. Solo mode: tests written first, shown red, then implementation.

## What changed
- New token `ThemeToken.onPrimary` (#FFFFFF light, #0F1A17 dark): colorset `Colors/Primary/onPrimaryColor.colorset`, `Color.onPrimaryColor` in `AppColors.swift` (hex documented), row in `ThemeTokenTable`.
- New `DesignSystem/Colors/HeaderGradientSpec.swift`, pure data plus Colors: light = top stop the brand green `primary`, bottom stop primary at 70% over `textPrimary` (#1F4238 region), words `onPrimary`; dark = brand green at 30% (top) and 16% (bottom) over `backgroundPrimary` (a tinted dark green), words `textPrimary`; motif opacity 0.16 in the words' color (`motifColor`).
- `DashboardHeaderView`: background is `DashboardHeaderBackground` (gradient, rounded bottom corners 32, a snowflake at 16% in the top trailing corner, clipped to the header shape, `accessibilityHidden`). Greeting, sentence headline, supporting line and the sentence icon use `HeaderGradientSpec.textColor`. The sentence icon is no longer the metric/gold/cranberry color (those are not made for a dark green background; the tone is carried by the words and the chip). Pill, plus button, tone chip and stat cells keep their own opaque fills and styles, unchanged.
- One-line addition in `Features/Items/Components/ItemStatusStyle.swift` (`Color(token:)` switch, new `.onPrimary` case): the compiler requires it for the new enum case. This file is outside the Dashboard/DesignSystem area; it is the only edit outside it.

## Interpretation to confirm
The brief asked for on-primary against the gradient stops in light and dark. In dark the design language puts `text` (not on-primary) on a tinted dark green, and on-primary (#0F1A17) on a dark green would be about 1.1:1. So the test measures the header's real words per mode (on-primary in light, text in dark) against every stop, and separately asserts on-primary on the brand green fill in both modes (4.5 or more; this covers chips and pressed fills that use on-primary on primary).

## Tests (first, red)
New `HeaderGradientSpecTests` (11 cases, some parameterised): token values and colorset name, motif 16%, word tokens, two stops, light top stop is the brand green, dark stops are dark tints, words at worst stop at least 4.5:1 in light and dark, same with the motif under the words, on-primary on primary light and dark at least 4.5, quiet pill words, plus icon and emphasized pill label each at least 4.5 on their own fills.
Red: `scripts/test.sh` -> `--- xcodebuild exit status: 65 --- tests: 0 passed` (compile errors: `ThemeToken.onPrimary` and `HeaderGradientSpec` did not exist).

Existing tests edited (reason: a 21st token exists): `ThemeTestSupport` (expected hex and colorset name tables get `.onPrimary`), `ThemeTokenTableTests.tokenCount` 20 -> 21, `ThemeAssetCatalogTests.noExtraColorsets` 22 -> 23 colorsets. One intermediate failure: `SurfaceSourceScanTests.opacityOnAColorIsOnlyDerivedFromAThemeToken` flagged `.opacity(` in the header view; fixed in code (the motif color lives in `HeaderGradientSpec.motifColor`), the scan is untouched.

## Results (raw)
```
scripts/build.sh      -> ** BUILD SUCCEEDED **
scripts/test.sh       -> --- xcodebuild exit status: 0 ---
                         --- tests: 5966 passed, 0 failed, 0 skipped ---
scripts/ui-test.sh Smoke -> run 1: pass, 1 passed, 0 failed, 0 skipped, 26s, exit 0
scripts/ui-test.sh Screenshots -> run 1: pass, 4 passed, 0 failed, 0 skipped, 717s, exit 0
```
Attempts: unit loop took 3 runs (Foundation import in my test, then the opacity scan); different signatures each time, none repeated.
The Dashboard plan (header, pill layout, stat cell layout UI tests) is run once in full after S3, as instructed; the three classes were not run separately after S1.

## Screenshots (viewed, exported to the scratchpad, not committed)
- dashOver light: solid brand green header with rounded bottom, white greeting, sentence and icon, snowflake at the top right behind the plus button and the headline's right end; pill (secondary-bg fill, dark words), white plus circle with green plus, light stat cells with their own tints; all legible. The snowflake sits under the end of "for" but stays faint.
- dashOver dark: tinted dark green header, light words, pill and plus circle dark (the plus circle separates from the header only by a thin border and the green plus; it is visible but low in edge contrast, about 1.3:1 for the circle against the header, not asserted), cells dark-tinted. No text problem.
- dashOver accessibility5: plus button top right, pill on its own row wrapping at spaces, greeting and a very large headline on green, all legible; the snowflake is partly hidden behind the plus button. The headline wraps `$30.00 over / budget for ...` (S2 addresses pairs).
- Seen, for S2: the budget stat cell sub line "over $1,000.00" breaks after "over".

## Deviations
- Dark plus circle edge contrast is low (see above); the icon and its fill meet 4.5:1. Not changed (design language gives the circle a surface fill and a hairline).
- Sentence icon is the words color in every tone.

## Not done or partial
- Header UI tests, DashboardPillLayoutUITests and DashboardStatCellLayoutUITests were not run after S1 alone (see above; they run in the post-S3 Dashboard plan).
- Dark and accessibility5 images of the Compact and Rows densities were exported but not individually viewed in this story.
- The skeleton blocks in the loading header were not viewed on the new green background.
