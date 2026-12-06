# POLISH2-3 implementation (R4 archive sheet detent, R5 dark open segments)

Solo mode, branch feat/polish2-record-sheet-a11y, nothing committed.

## Changes

R4 detent
- New `DesignSystem/Components/DestructiveSheetDetents.swift`: pure `detents(measuredHeight:isAccessibilitySize:)`. Returns `[.height(measured)]` at normal sizes once measured; `[.medium, .large]` (today's) before measurement, for a zero height, and at accessibility sizes.
- `DestructiveConfirmationSheet.swift`: measures the padded content with `onGeometryChange`, reads `dynamicTypeSize.isAccessibilitySize`, passes the result to `appSheetChrome(detents:)`. The buttons moved into a `buttons` computed property (the existing "bodies under 40 lines" scan test would otherwise fail). Copy, buttons and identifiers unchanged.
- The Leave sheet uses the same component (`confirmationSheet` in ListDetailView+Sheets), so it gets the same fitting. I did not look at a Leave screenshot; its UI test (testLeave_...) passes.

R5 token
- New token `ThemeToken.openSegment` / colorset `openSegmentColor` (Assets.xcassets/Colors/Border/openSegmentColor.colorset) / accessor `Color.openSegmentColor`. Light #E2E2E2 (same as border, unchanged). Dark #3D5750. The `border` token is untouched.
- Used in `DashboardCardView.swift` (legend Open swatch, per-item segments, continuous track). `DashboardItemsBar` is shared by Detailed, Compact (DashboardDenseEntryView) and Rows, so all three get it. The List detail screen draws no open/bought progress segments in code (only PriorityBars, which are a different thing), so nothing to change there.
- No lighter step exists in the dark palette between border #2C3F3A and textMuted #9AA5A1 (which is a text color), so I lightened the border by 8 points of HSL lightness: border HSL ~ (164.2, 17.8%, 21.0%) -> L 29.0%, same H and S -> RGB (61, 87, 80) = #3D5750.

Out-of-list file: `Features/Items/Components/ItemStatusStyle.swift` got one line (`case .openSegment: self = .openSegmentColor`) in the exhaustive `Color(token:)` switch. It was required to compile; flagging as a scope item.

## Contrast vs dark surface #1E2E2A (WCAG)
Channel c/255 -> linear: c <= 0.03928 ? c/12.92 : ((c+0.055)/1.055)^2.4. L = 0.2126 R + 0.7152 G + 0.0722 B. Ratio = (L_light+0.05)/(L_dark+0.05).
- Surface #1E2E2A: L = 0.02397
- Old #2C3F3A: L = 0.04396, ratio (0.09396)/(0.07397) = 1.27:1
- New #3D5750: L = 0.08388, ratio (0.13388)/(0.07397) = 1.81:1
Still a subtle track (below 3:1 for graphics), as the brief asked for "one step lighter", not a full graphic-contrast fix. Say if you want it higher.

## Tests (written first)
New `OpenSegmentTokenTests`, `DestructiveSheetDetentsTests`; updated `ThemeTestSupport` (expected hex and colorset name), `ThemeTokenTableTests` token count 21 -> 22, `ThemeAssetCatalogTests` colorset count 23 -> 24; each changed expectation cites R5 in a comment. No test weakened. Honest note: I did not run a separate red build before implementing (the new symbols simply did not exist, so they could not compile); the red state was by construction, not observed.

## Commands and raw lines
- First verify: FAILED, `Every function and every body in the new files is under 40 lines` (sheet body too long); fixed by extracting `buttons`. (1 fix cycle; an earlier build error `isAccessibilityCategory` -> `isAccessibilitySize` was a compile fix.)
- Second `scripts/verify.sh`:
  - `Test run with 6792 tests in 613 suites passed after 103.247 seconds with 1 known issue.`
  - ` 153s  unit tests`, `  59s  ui smoke`, ` 270s  total`
  - `=== verify: OK ===`
- `scripts/ui-test.sh Full --only ListDetailSheetsUITests`: `run 1: pass, 11 passed, 0 failed, 0 skipped, 208s, exit 0` / `--- overall: pass ---`
- `scripts/ui-test.sh Full --only DashboardDensityUITests`: `run 1: pass, 3 passed, 0 failed, 0 skipped, 98s, exit 0` / `--- overall: pass ---`
- `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailSheetsScreenshotPackUITests/testScreenshotPack_archiveConfirmation`: `1 passed, 0 failed`, overall pass. Attachments exported to /tmp/p23-att1 (light, dark, accessibility5, accessibility5-dark frames).
- `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only DashboardNearScreenshotPackUITests`: `1 passed, 0 failed`, overall pass. Attachments in /tmp/p23-att2 (dark/light/a11y frames for detailed, compact, rows).

## What I looked at
- archiveConfirmation-light-01: the sheet now ends shortly after Cancel; about 190 px (of a ~850 px sheet, roughly 22%) of blank remains below Cancel, down from about 45%. That remainder is the bottom padding plus the home-indicator safe area, which the measured height does not include as content. Not zero, so a judgment call: is that acceptable or should the safe-area inset be considered.
- dashNear-dark-detailed: the open segments and the legend Open swatch are visibly lighter than before and distinguishable from the card, and the filled segments are unchanged.

## What I did not look at
The archiveConfirmation dark and accessibility5 frames (only the test passing and the code path: at accessibility sizes the detents are the unit-tested `[.medium, .large]`), the Leave sheet screenshot, dashNear compact and rows frames, light-mode dashboard frames. Detent behaviour was verified by unit tests, scan tests, one screenshot and the UI tests, not by measuring other sizes.

## Not done or partial
- No separate observed red run (see above).
- Contrast of the new open segment is 1.81:1, not the 3:1 graphic guideline.
- Remaining blank space (~22%) below Cancel from safe area.
- Edited one file outside the named scope (ItemStatusStyle.swift, one line, compile-required).
- Not committed; the Docs/ reports for the whole package are for the later story.
