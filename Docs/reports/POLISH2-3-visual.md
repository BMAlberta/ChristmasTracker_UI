# POLISH2-3: Archive sheet detent (R4) and dark-mode open segments (R5)

Solo path (implementer); convention-reviewer: no hard blocks, no warnings. Full log: `POLISH2-3-implementation.md`.

## What changed

**R4 (Archive confirmation detent).** New pure `DesignSystem/Components/DestructiveSheetDetents.swift`. At normal Dynamic Type sizes the sheet gets `[.height(measured)]` from `onGeometryChange` on its padded content. Before the first measurement, for a zero height, and at accessibility sizes it keeps `[.medium, .large]` exactly as before. `DestructiveConfirmationSheet.swift` also moved the buttons into a `buttons` property (body-length scan). Copy, buttons and identifiers are unchanged. The Leave sheet uses the same component and fits the same way.

**R5 (dark open segments).** New token `openSegment`, colorset `openSegmentColor` (Assets `Colors/Border/`), accessor `Color.openSegmentColor`, in the token table. Used for the open (unbought) segments of the Dashboard items bar (Detailed, Compact, Rows share `DashboardItemsBar`) and the legend "Open" swatch (`DashboardCardView.swift`). The `border` token is untouched. List detail draws no open/bought segments in code (only priority bars), so nothing changed there. One-line change in `Features/Items/Components/ItemStatusStyle.swift` (`case .openSegment`) to keep the exhaustive `Color(token:)` switch compiling.

| | Light | Dark |
|---|---|---|
| Old (`border`) | #E2E2E2 | #2C3F3A |
| New (`openSegment`) | #E2E2E2 (unchanged) | #3D5750 |

The dark palette has no lighter step between border (#2C3F3A) and textMuted (#9AA5A1, a text colour), so the border was lightened by 8 points of HSL lightness (21.0% to 29.0%).

Contrast against the dark surface #1E2E2A (WCAG relative luminance; surface L 0.02397):
- Old #2C3F3A: L 0.04396, ratio (0.04396+0.05)/(0.02397+0.05) = 1.27:1.
- New #3D5750: L 0.08388, ratio 0.13388/0.07397 = 1.81:1.
Still a subtle track (below 3:1); the brief asked for one step lighter and the count text carries the meaning.

Tests: new `OpenSegmentTokenTests`, `DestructiveSheetDetentsTests`; `ThemeTestSupport`, `ThemeTokenTableTests` (21 to 22 tokens), `ThemeAssetCatalogTests` (23 to 24 colorsets) changed with R5 in the comment; nothing weakened. A separate red run was not observed (the new symbols did not exist, so the tests could not compile before implementation).

## Commands and raw results

- `scripts/verify.sh`: `Test run with 6792 tests in 613 suites passed after 103.247 seconds with 1 known issue.` then `=== verify: OK ===` (270s total). The first run failed on the body-length scan and a compile error; both were fixed.
- `scripts/ui-test.sh Full --only ListDetailSheetsUITests`: 11 passed, 0 failed.
- `scripts/ui-test.sh Full --only DashboardDensityUITests`: 3 passed, 0 failed.
- `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailSheetsScreenshotPackUITests/testScreenshotPack_archiveConfirmation`: 1 passed, 0 failed. Exported to `/tmp/p23-att1`.
- `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only DashboardNearScreenshotPackUITests`: 1 passed, 0 failed. Exported to `/tmp/p23-att2`.

## Tool status

All scripts ran. No zip is produced by a repo script (see POLISH2-2); the exports are xcresult attachments in /tmp.

## Looked at

Me: archiveConfirmation light-01 (copy and both buttons intact; the sheet now ends shortly below Cancel). The implementer: dashNear dark detailed (open segments and legend swatch clearly lighter than the card, filled segments unchanged).
Not looked at: archive dark, accessibility5 and accessibility5-dark frames (so "unchanged at accessibility sizes" is covered by the code path and the unit tests, not by eye), the Leave frame, dashNear compact and rows, and any light-mode dashboard frame (light is unchanged by the colorset values).

## Deviations

- The sheet is not perfectly tight: in the light frame about 22% of the sheet is still blank below Cancel (down from about 45%). That remainder is the bottom padding plus the home-indicator safe area, which the measured content height does not include.
- One out-of-named-scope file (`ItemStatusStyle.swift`, one line) was needed for the new token.

## Not done or partial

- **Partial:** the Archive sheet still has the padding and safe-area blank noted above; accounting for the safe-area inset would tighten it further (not done, say if wanted).
- Accessibility sizes, dark and Leave frames of the Archive sheet were not looked at.
- The new dark value reaches only 1.81:1 against the surface.
