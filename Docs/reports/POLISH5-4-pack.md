# POLISH5-4: screenshot pack (F8), manifest, visual check of P5-1 to P5-3

Solo story, branch `feat/polish5-list-detail-polish`. Test code, docs, and one production constant (the Edit list nav-bar allowance, see the follow-up section). The three uncommitted `Docs/design` files were not touched.

## What changed

- `ChristmasTrackerUITests/ListDetailPurchaseScreenshotPackUITests.swift`, `testScreenshotPack_toast` (F8): no longer uses the generic capture loop (a shot, then swipes and more shots, which caught the toast mid-fade in frame 02 and gone in frame 06). It waits for `toast` with `waitForExistence`, shoots at once, attaches ONE frame per mode (`listDetailPurchase-toast-<mode>-01`) and does not swipe. Then it asserts the sheet is gone. UI test launches run with animations off, so the toast is at rest when it exists.
- `ListDetailBody3ScreenshotPackUITests.swift`, new `testScreenshotPack_groupHeaders` (task 2): shopper body at accessibility5 (light and dark with the full matrix, accessibility5 light otherwise). Scrolls (bounded) until `list.group.bought`, shoots, then `list.group.surprises`, shoots. Names `listDetailBody-groupHeaders-<mode>-<bought|surprises>`.
- `ListDetailSheetsScreenshotPackUITests.swift`, new `testScreenshotPack_membersLarge` (task 2): Members sheet of `mock-list-shared` (`listMembers`) at accessibility5, same mode rule, a frame at the top and after each swipe. Names `listDetailSheets-membersLarge-<mode>-<nn>`.
- Production: only the follow-up fix below (`AppSize.sheetNavigationBar` 56 to 72, plus one unit test). `ui-test-conventions.md` was NOT updated (outside the Gate 1 scoped list; see "Not done").

## Commands and raw output

Attempt log (stuck detector):

1. Main run, 11 selections, `CT_SCREENSHOT_MATRIX=full`:
   `scripts/ui-test.sh Screenshots --only ListDetailSheetsScreenshotPackUITests/testScreenshotPack_membersOwner --only ListDetailSheetsScreenshotPackUITests/testScreenshotPack_membersLarge --only ListDetailSheetsScreenshotPackUITests/testScreenshotPack_editList --only ListDetailSheetsScreenshotPackUITests/testScreenshotPack_actionsOwner --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_toast --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_sheetEmpty --only ListDetailStatesScreenshotPackUITests/testScreenshotPack_itemsUnavailable --only ListDetailBody3ScreenshotPackUITests/testScreenshotPack_groupHeaders --only ListDetailBodyScreenshotPackUITests/testScreenshotPack_shopperCompact --only DashboardNearScreenshotPackUITests --only DashboardScreenshotPackUITests`
   `run 1: fail, 10 passed, 1 failed, 0 skipped, 371s, exit 65, bundle /tmp/ct-ui-results-Screenshots-1796586682-1.xcresult`; failure `XCTAssertTrue failed - toast light: the toast was gone before the shot`. Cause: my first toast version queried the sheet and the toast frame before the shot (about a second per query) and the toast lives about two seconds. Result file `build/ui-test-results/ae57c38942-Screenshots-20261206-145122.txt`.
2. Toast only, after dropping the pre-shot queries: `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_toast`
   `run 1: pass, 1 passed, 0 failed, 0 skipped, 118s, exit 0, bundle /tmp/ct-ui-results-Screenshots-1796587088-1.xcresult`, `--- overall: pass ---`. Different signature from attempt 1 (fixed).
3. After looking at the group header frames: the `bought` frame had overshot (page order is open, bought, surprises; the loop looked for surprises first, so scrolling on for bought passed it). Reordered to bought first. `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailBody3ScreenshotPackUITests/testScreenshotPack_groupHeaders`
   `run 1: pass, 1 passed, 0 failed, 0 skipped, 91s, exit 0, bundle /tmp/ct-ui-results-Screenshots-1796587270-1.xcresult`, `--- overall: pass ---`.

`scripts/verify.sh` raw summary:

```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   1s  derived spec
  10s  build
  14s  configuration check
 128s  unit tests
  57s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 237s  total
=== verify: OK ===
```

(`--- tests: 6826 passed, 0 failed, 0 skipped ---` in the unit step.)

## Manifest

The four `manifest.json` files are copied into the repo: `Docs/reports/POLISH5-4-manifests/main.json`, `toast.json`, `groups.json` and `editlist.json` (the PNGs themselves are not in the repo). They map attachment UUIDs to names. Exported with `xcrun xcresulttool export attachments`, into new empty folders outside the repo (not durable):

- `/tmp/p54-editlist/manifest.json` (`editlist.json`): Edit list after the follow-up fix (10 frames, see "P5-1 follow-up fix pass").

- `/tmp/p54-main/manifest.json`: main run (bundle 1796586682-1). Its toast test failed, so its toast attachments are only a screen recording and event screenshots; its group header frames are the pre-fix ones (bought frames overshot). Use the two folders below for those.
- `/tmp/p54-toast/manifest.json`: toast, final code (4 frames).
- `/tmp/p54-groups/manifest.json`: group headers, final code (4 frames).

Attachment names (PNG files in the folders are named by UUID; the manifest maps UUID to name):

- Toast (`/tmp/p54-toast`): `listDetailPurchase-toast-{light,dark,accessibility5,accessibility5-dark}-01`.
- Group headers (`/tmp/p54-groups`): `listDetailBody-groupHeaders-accessibility5-{bought,surprises}` and `listDetailBody-groupHeaders-accessibility5-dark-{bought,surprises}`.
- `/tmp/p54-main`:
  - `listDetailSheets-actionsOwner-{light,dark,accessibility5,accessibility5-dark}-01`
  - `listDetailSheets-editList-light-01..02`, `-dark-01..02`, `-accessibility5-01..03`, `-accessibility5-dark-01..03`
  - `listDetailSheets-membersLarge-accessibility5-01..03`, `-accessibility5-dark-01..03`
  - `listDetailSheets-membersOwner-light-01`, `-dark-01`, `-accessibility5-01..03`, `-accessibility5-dark-01..03`
  - `listDetailPurchase-sheetEmpty-light-01`, `-dark-01`, `-accessibility5-01..02`, `-accessibility5-dark-01..02`
  - `listDetailStates-itemsUnavailable-light-01`, `-dark-01`, `-accessibility5-01..07`, `-accessibility5-dark-01..07`
  - `listDetailBody-shopperCompact-light-01..03`, `-dark-01..03`, `-accessibility5-01..09`, `-accessibility5-dark-01..09`
  - `dashNear-{light,dark}-{detailed,compact,rows}`, `dashNear-accessibility5-{detailed,compact,rows}` and `-lower` of each
  - `dashFresh`: the same 12 names

## Observations (looked at the PNGs)

Looked at: toast light-01 and accessibility5-01; membersLarge accessibility5-01 and -02; membersOwner light-01; actionsOwner light-01; editList light-01 and -02; sheetEmpty accessibility5-02; itemsUnavailable accessibility5-01; shopperCompact light-01, light-02 and accessibility5-05; dashNear light-rows, accessibility5-rows and accessibility5-rows-lower; dashFresh dark-rows; group headers accessibility5 light surprises and bought (pre-fix and post-fix), dark bought and dark surprises. NOT looked at: the other dark and accessibility5-dark frames of these scenarios, dashNear dark-rows, dashFresh accessibility5, the remaining members and compact frames.

- **F8 toast: good.** Light-01 and accessibility5-01 both show the toast "Purchase recorded" fully drawn, at rest, with the sheet gone. It overlays the list over the bottom rows and the tab bar (as designed, an overlay). At accessibility5 the text wraps to two lines inside the toast; fine. Dark and accessibility5-dark toast frames not looked at.
- **F1 Members names: good.** At accessibility5 (light, membersLarge -01 and -02) the row is stacked: avatar then the name block at full width and the role below, then a full-width red text button "Remove Pat Sample" / "Remove Casey Member". Names wrap between words ("Casey / Member", "Jordan / Sample"); no word breaks mid-word. Normal size (light) is unchanged: names, roles, icon-only Remove on the right.
- **F2 header wrapping: good at accessibility5.** `SURPRISES · 3` and `BOUGHT · 4` each sit on one line, no mid-word break, no line starting with a dot; the icon tile is stacked above the label (light and dark). Design remark: the stacked tile is large (about 110pt square), so the header looks heavy; the design chat may want it capped.
- **F6 Compact pill: good at normal size.** In the light Compact list, short pills sit on the meta line to the right of "High $249.99" ("Already bought", "Bought by you", "Wrapped", "Gifted", "Surprise"); "2 of 3 bought" for Winter Hiking Boots wraps below the meta line because it would not fit next to "High $129.00 · Qty 3" (as designed). At accessibility5 the Compact rows are stacked and the pill ("Already") is below (it cannot fit); I did not see a case at accessibility5 where a pill fits on the meta line.
- **F7 dark tile: partly seen.** dashFresh dark-rows shows the own-list tile "A" in dark: readable, a clear green tint on the card. The case the brief names, own-list tile in dark at accessibility5, is NOT captured: the Dashboard pack has no accessibility5-dark mode, and no scenario run here shows an own-style tile in dark at accessibility5 (the list detail header tile in the group header scenario is not in view). Not verified by eye.
- **Q4 tone tile: good at normal size, not visible at accessibility5.** dashNear light-rows: Tommy D. has a gold-tinted tile with a dark warning triangle and the "Near limit" tag. At accessibility5 the Rows entries show no tile at all (name, meta, then the tag below), so Q4 cannot be seen there. Alert (Over by) not looked at (dashOver not run).
- **R11 button padding: good.** sheetEmpty accessibility5-02: "Enter the total cost" on two centred lines inside the button with clear space above and below (about 40pt either side of the text at 3x), well over the 14pt rule; the button is tall and the label is not touching the edges. The enabled "Record purchase" state was not looked at.
- **F4 sheet heights.**
  - Actions (light): fits its three rows; about 12% of the sheet is blank under "Archive list" (bottom padding and home indicator area). Fit, not medium or large.
  - Members (light): fits: ends below Close with a small blank. Fit.
  - Edit list (light-01, -02): NOT clearly fit. The sheet top is at about 20% of the screen height (not a full-screen large detent and not a half sheet), so a measured height was applied and the medium/large fallback is not in play. But the content is slightly taller than the sheet: -02 shows the form scrolled by about 20pt after a swipe, while -01 has about 40pt of blank under "Visibility" (the allowance for the nav bar and the home indicator is off by a small amount). Honest status: Edit list fits approximately; the 56pt estimate is a little short at normal size. Not looked at at accessibility5.
- **F3 items unavailable (bonus).** accessibility5-01: header wraps by word ("For Tommy D. · / 2031 · Private · / 2 members" and "Winter / Wonderland"); banner reads "Couldn't load the items." (partly scrolled off in this frame); Retry and the card below not looked at.

Nothing visibly failed. Open visual doubts: Edit list height (small mismatch), F7 dark accessibility5 and Q4 at accessibility5 are not demonstrable with this pack.

## P5-1 follow-up fix pass: Edit list fit height

Finding (above): at normal size the Edit list sheet scrolled by about 13pt and showed blank under Visibility, so the `AppSize.sheetNavigationBar` allowance (56) was too small. Measured from the P5-4 frames: sheet top (grabber) to the first form row is about 70pt.

- Production change: `DesignSystem/Spacing/AppRadius.swift`, `AppSize.sheetNavigationBar` 56 to 72. One value, the smallest change; the measurement (`onScrollGeometryChange` content height) is unchanged. Not a real measurement of the bar, so it stays an estimate for this iOS version and the Form's section spacing.
- Unit test first (red, then green): new `navigationBarAllowanceCoversTheMeasuredBar` in `ChristmasTrackerTests/DesignSystem/SheetFitDetentsTests.swift` (allowance at least 70, and the detent is measured plus allowance).
  - Red: `scripts/test.sh ChristmasTrackerTests/SheetFitDetentsTests` gave `--- tests: 4 passed, 1 failed ---` and `Expectation failed: AppSize.sheetNavigationBar >= 70 ... → 56.0`.
  - Green after the change: `--- tests: 5 passed, 0 failed, 0 skipped ---`.
- `scripts/verify.sh` after the follow-up (raw summary):

```
--- tests: 6827 passed, 0 failed, 0 skipped ---
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  10s  build
  14s  configuration check
 129s  unit tests
  57s  ui smoke
   5s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   1s  ui-test script tests
 237s  total
=== verify: OK ===
```

- Re-run: `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailSheetsScreenshotPackUITests/testScreenshotPack_editList` gave `run 1: pass, 1 passed, 0 failed, 0 skipped, 114s, exit 0, bundle /tmp/ct-ui-results-Screenshots-1796587825-1.xcresult`, `--- overall: pass ---`. Exported to `/tmp/p54-editlist`, manifest `Docs/reports/POLISH5-4-manifests/editlist.json`. One attempt, no stuck signal.
- Looked at (PNGs): light-01, light-02, accessibility5-01.
  - Light normal size: the whole form (List Details through Visibility) is on screen with the Visibility card ending with about 50pt of space to the sheet's bottom edge, which is the home-indicator area plus the form's own bottom margin. light-01 and light-02 are identical: the swipe moved nothing, so there is no scroll and no large blank. Fits.
  - Accessibility 5: the sheet is the medium detent (top at about half the screen) and the form is cut off at "Year / 2031"; it scrolls, as intended. Not looked at: dark and accessibility5-dark frames of this run.
  - Side note (not part of this fix): at accessibility 5 the name fields truncate ("Tommy's Wi…", "Winter Wond…"); that is the Edit list form itself, out of scope here (Forms spec).
- The earlier exports in `/tmp/p54-main` still hold the pre-fix Edit list frames; the observation for F4 Edit list above describes those (before the fix).

## Deviations

- Scenarios run: a selected subset (11 test selections, one test per class where a class has several) rather than the whole Screenshots plan; the full plan was not run.
- The groupHeaders and membersLarge tests are new pack tests; with the default light-only matrix they run accessibility5 light only (they exist for accessibility5).
- The toast frame is "settled" by the animations-off launch plus existence, not a measured frame comparison (a first version with frame comparison failed, see attempt 1).
- The `Thread.sleep` of P5-3 in `ListDetailPrimaryButtonLargeTextUITests` was not touched.

## Not done or partial

- No durable zip; exports are /tmp folders (no repo script makes a zip, as in POLISH2).
- F7 at accessibility5 dark and Q4 at accessibility5 not captured or seen (see above); would need an accessibility5-dark mode in the Dashboard pack, or a list detail own-list scenario, plus Rows at accessibility5 showing a tile (it does not).
- Edit list fit height: fixed in the follow-up pass (allowance 72); the 72 is still an estimate, not a measured bar height, and was checked by eye at normal size only (light).
- `Docs/process/ui-test-conventions.md` not updated with the new `toast`, `groupHeaders` and `membersLarge` scenario names (outside the scoped list).
- Not looked at: the dark and accessibility5-dark frames not listed above, Record purchase enabled state, Leave sheet, dashOver.
- Not committed.
