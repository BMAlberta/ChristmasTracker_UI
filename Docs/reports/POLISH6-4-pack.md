# POLISH6-4: V1 to V3 on-screen verification and screenshot pack

Solo story, branch `feat/polish6-list-detail-dashboard-polish`. No production change: no V item failed on screen. One new pack test. The three uncommitted `Docs/design` files and `Docs/reports/POLISH6-gate1.md` were not touched or staged.

## What changed

- `ChristmasTracker/ChristmasTrackerUITests/DashboardOverScreenshotPackUITests.swift`: new `testScreenshotPack_dashOverRowsAccessibility5Dark` (only with `CT_SCREENSHOT_MATRIX=full`, skipped otherwise). The Dashboard pack has no accessibility5-dark mode, so this test launches `dashOver` in Rows at accessibility5 dark and attaches `dashOver-accessibility5-dark-rows` and `-lower`.
- `Docs/reports/POLISH6-4-manifests/pack.json` (final name to source attachment name and UUID) and `export.json` (the raw xcresulttool manifest).
- This report. No other file.

## Commands and raw output

One attempt (no stuck signal):

`CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only DashboardOverScreenshotPackUITests --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_errorBanner --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_sheetEmpty --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_typedCost --only ListDetailBody2ScreenshotPackUITests/testScreenshotPack_emptyRecipient --only ListDetailBody4ScreenshotPackUITests/testScreenshotPack_recipient --only ListDetailStatesScreenshotPackUITests/testScreenshotPack_itemsUnavailable --only ListDetailBody3ScreenshotPackUITests/testScreenshotPack_groupHeaders --only ListDetailSheetsScreenshotPackUITests/testScreenshotPack_membersLarge`

```
run 1: pass, 10 passed, 0 failed, 0 skipped, 356s, exit 0, bundle /tmp/ct-ui-results-Screenshots-1796596673-1.xcresult
--- overall: pass ---
--- result file: build/ui-test-results/c0bb5d7fae-Screenshots-20261206-173753.txt ---
```

(`DashboardOverScreenshotPackUITests` as a class selection ran its two tests, `testScreenshotPack_dashOver` and the new one.) The whole Screenshots plan was NOT run.

Export: `xcrun xcresulttool export attachments --path /tmp/ct-ui-results-Screenshots-1796596673-1.xcresult --output-path /tmp/p64-export` (new empty folder, with `manifest.json`).

Pack: `/tmp/polish6-pack` (21 PNGs plus `manifest.json`), built by `/tmp/p64-scripts/pack.sh` (cp one file at a time). Zip: `/tmp/polish6-pack.zip`.

`scripts/verify.sh` raw summary:

```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  12s  build
  14s  configuration check
 131s  unit tests
  59s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  12s  release script tests
   1s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 243s  total
=== verify: OK ===
```

## V items (each PNG below was opened with the Read tool)

### V1 Retry label (F5): looks right
Scenario: `listDetailPurchase-errorBanner` (existing, fixture `purchaseError`).
- `v1-retry-banner-light.png`: the Record purchase error banner ("Something went wrong on the server. Please try again later.") has two buttons, "Retry" and "Dismiss". No "Try Again" anywhere.
- `v1-retry-banner-accessibility5.png`: same, stacked, "Retry" then "Dismiss". The banner's top is scrolled partly off (the frame is at the scroll position the pack left it).
The message body still contains the words "try again later"; that is server error copy, not the button label.

### V2 Own-list gift avatar tile (F7) at accessibility5 dark: looks right (subtle)
Scenarios `listDetailBody-emptyRecipient` and `listDetailBody-recipient`, first frame of accessibility5-dark (the pack already attached them with the full matrix; the POLISH5 report was wrong that no such frame existed in the pack, it was not looked at there).
- `v2-own-tile-emptyRecipient-accessibility5-dark.png` and `v2-own-tile-recipient-accessibility5-dark.png`: the header tile (gift icon, about 110pt) is a lighter green square than the dark green header behind it, with a clear green gift icon. It reads against the header. It is a gentle step, not a strong contrast. The unit test `ownTileFillIsLiftedInDark` (P5-3) pins the lift. No fix, so no new unit test.
- Caveat: the tile here sits on the header gradient, not on a card. I did not look at an own-list tile on a card at accessibility5 dark (the Dashboard "YOUR LIST" avatar is dropped at accessibility sizes, see V3).

### V3 Dashboard Rows "Over by" tile: seen at normal sizes; NOT visible at accessibility5 (by design of the current layout, reported as a deviation)
Scenario `dashOver`, Rows.
- `v3-over-tile-rows-light.png`: Jordan Sample's tile is a cranberry-tinted (pink) rounded square with a cranberry exclamation-in-circle icon, beside the "Over by $30.00" tag. Tommy D.'s tile above is gold with a dark warning triangle ("Near limit"). Matches spec 01 5.3.
- `v3-over-tile-rows-dark.png`: Jordan's tile is a dark red-brown tint with a light cranberry/red icon; Tommy's is dark olive with a light warning icon. Reads correctly.
- `v3-over-tile-rows-accessibility5.png`, `-lower.png`, `v3-over-tile-rows-accessibility5-dark.png`, `-dark-lower.png`: at accessibility5 Rows entries have NO tile. The first screen is the header only; the lower frames show the section header "SHOPPING FOR", the view switch and Tommy D. with name, meta line and the "Near limit" tag stacked below, without an avatar. Jordan's (Over by) entry is below the fold in all four frames, so I did NOT see the Over by entry at accessibility5, but the layout code applies to every entry.
- Cause (code, `DashboardDenseEntryView`): "At accessibility text sizes the avatar and the chevron are dropped and the tag sits under the words" (`if !isLargeText { avatar }`). Spec 01 5.3 describes the tile, and spec 01 section 7 says stat cells reflow and cards grow at the largest sizes; neither says the tile must show at accessibility sizes. So per the instruction I did not change production. This is a deviation to decide in design: if the tone tile should show at accessibility5, the avatar drop in `DashboardDenseEntryView.topLine` is the place (outside this story's scope).

## Required frames (all looked at)

| Frame | Source attachment | Verdict |
|---|---|---|
| `f9-no-cache-banner-light.png` | `listDetailStates-itemsUnavailable-light-01` | "Couldn't load the items." with a Retry button only, no Dismiss; "Items unavailable" card below. |
| `f9-no-cache-banner-accessibility5.png` | `...accessibility5-02` | Same at accessibility5, stacked: message, "Retry" only, then the card. Frame 01 (banner partly off screen) is not in the pack. |
| `f10-group-header-bought-accessibility5.png`, `...-surprises-accessibility5.png` | `listDetailBody-groupHeaders-accessibility5-{bought,surprises}` | Icon tile is a small square above the label (about 44pt, not the old 110pt); "BOUGHT . 4" and "SURPRISES . 3" each on one line. |
| `f10-group-header-bought-accessibility5-dark.png`, `...-surprises-accessibility5-dark.png` | `...accessibility5-dark-{bought,surprises}` | Same in dark; tiles about 44pt. |
| `f11-members-accessibility5-01.png`, `-02.png` | `listDetailSheets-membersLarge-accessibility5-01`, `-02` | Alex Sample, Pat Sample rows: the avatar's top lines up with the top of the name. Frame 02: Jordan Sample wraps to two lines ("Jordan / Sample") and the J tile's top is level with the first name line; "Remove Casey Member" full width. |
| `f12-record-purchase-empty-accessibility5-top.png`, `-scrolled.png` | `listDetailPurchase-sheetEmpty-accessibility5-01`, `-02` | Empty state: "Total cost" label ABOVE the field, `$ 0.00` placeholder on its own line below it; field not squeezed. Frame 02 shows the disabled "Enter the total cost" button. |
| `f12-record-purchase-typed-accessibility5.png` | `listDetailPurchase-typedCost-accessibility5-03` | Typed `$ 20` below the "Total cost" label, keyboard up with Done. Label above field here too. |
| `v1-...`, `v2-...`, `v3-...` | see above | see above |

f11 note: no long-name fixture exists, so the frames use the existing rows. The longest name in `listMembers` wraps to two lines ("Jordan Sample", "Casey Member"), not three; the three-line wrap of the F11 unit/UI test is the header title, not a member name. `MockListRepository` was not edited.
f12 note: I LOOKED at the empty state and the label really is above the field (at accessibility5 light). I saw no beside-the-field layout in either state, consistent with P6-2 not being able to reproduce the old bug. The normal-size frame `v1-retry-banner-light.png` shows label and field side by side, as designed at normal size.

## Frames NOT looked at
All other exported attachments: dark and accessibility5-dark of sheetEmpty, typedCost, errorBanner, itemsUnavailable, membersLarge; light/dark frames 01 of emptyRecipient and recipient; the remaining typedCost frames (01, 02, 04, 05); recipient/emptyRecipient frames 02 and 03; `dashOver` detailed and compact frames; `dashOver-light-detailed-lower`. They are in `/tmp/p64-export` only.

## Deviations
- V3 at accessibility5: Rows show no tile (avatar dropped in code at accessibility sizes); the Over by entry was also below the fold in the frames. Not fixed (spec does not require it).
- V2 evidence is the header tile on the header gradient, not a tile on a card.
- One new pack test added (dashOver Rows accessibility5 dark); the base Dashboard matrix still has no accessibility5-dark mode.
- Only selected tests were run, with the full matrix; the full Screenshots plan was not.
- In the zip/manifest step I used `mkdir -p`, one `cd` in a subshell and `;` in a single command, against the one-command-at-a-time habit.
- The pack file names are renamed copies; source names and UUIDs are in the manifest.

## Not done or partial
- No durable store for the PNGs: `/tmp/polish6-pack`, `/tmp/polish6-pack.zip` and `/tmp/p64-export` are not in the repo and may be cleared.
- The Over by entry at accessibility5 was not seen on screen (below the fold, no tile by design).
- No convention doc update (`ui-test-conventions.md` is outside scope).
- Not pushed.
