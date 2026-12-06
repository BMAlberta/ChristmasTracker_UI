# POLISH2-2 implementation (pack changes, test code only)

## Changed files
- `ChristmasTracker/ChristmasTrackerUITests/ListDetailPurchaseScreenshotPackUITests.swift`: `testScreenshotPack_typedCost` no longer uses `capture(...)`. Per mode it takes three frames: `listDetailPurchase-typedCost-<mode>-01` ("abc", error "Enter an amount like 24.99", label "Enter the total cost"), `-02` ("1000000", error "Enter an amount under $1,000,000"), `-03` (valid "20"). The app shows the error only after a tap on the invalid submit button (LST-25), so the pack taps `submit` once after typing "abc"; at accessibility5 it first swipes up until the button (now in the scroll) is hittable. Helpers `showCostAndError`, `scrollToCost`.
- `ChristmasTracker/ChristmasTrackerUITests/DashboardScreenshotPackCase.swift`: for the accessibility5 variants (Detailed, Compact, Rows) a new `captureScrolled` adds `<fixture>-accessibility5-<density>-lower` (same suffix as the existing `dashOver-light-detailed-lower`). It swipes up (max 6) until a card or row is on screen, stopping early when the last entry's identifier@minY does not change. Shared by all four Dashboard pack classes, so every fixture gets the three frames, only when `CT_SCREENSHOT_MATRIX=full` (a5 variants exist only then). Light-only runs are unchanged. No other pack changed.

## Commands and raw lines
- `scripts/verify.sh`: `=== verify: OK ===` (231s total; run after the Dashboard change and the first typedCost version, before the later pack edits; the UI test target was recompiled by every later ui-test run).
- `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_typedCost` (3 runs, attempts 1 to 3, each `run 1: pass, 1 passed, 0 failed`):
  - attempt 1 bundle `/tmp/ct-ui-results-Screenshots-1796495542-1.xcresult`
  - attempt 2 bundle `/tmp/ct-ui-results-Screenshots-1796495708-1.xcresult` (a5 keyboard-dismiss by tapping the title: frames worse, scrolled to the top, keyboard still up)
  - attempt 3 bundle `/tmp/ct-ui-results-Screenshots-1796495910-1.xcresult` (wait for keyboard to go, scroll up: same bad a5 frames)
- Dashboard, one class per command, all `run 1: pass, 1 passed, 0 failed`, `--- overall: pass ---`:
  - DashboardScreenshotPackUITests `/tmp/ct-ui-results-Screenshots-1796496143-1.xcresult`
  - DashboardNearScreenshotPackUITests `/tmp/ct-ui-results-Screenshots-1796496282-1.xcresult`
  - DashboardOverScreenshotPackUITests `/tmp/ct-ui-results-Screenshots-1796496418-1.xcresult`
  - DashboardAllBoughtScreenshotPackUITests `/tmp/ct-ui-results-Screenshots-1796496562-1.xcresult`

## Zip / manifest
No script in the repo makes a zip. `scripts/ui-test.sh` prints the xcresult bundle; the PNGs and `manifest.json` come from `xcrun xcresulttool export attachments --path <bundle> --output-path <new empty folder>`. Exports: `/tmp/p2-typed-export3/manifest.json` (typedCost, attempt 3), `/tmp/p2-d1-export`, `/tmp/p2-d2-export`, `/tmp/p2-d3-export`, `/tmp/p2-d4-export` (`manifest.json` in each). No zip was produced.
grep confirmed in manifests: typedCost has 12 names (`listDetailPurchase-typedCost-{light,dark,accessibility5,accessibility5-dark}-{01,02,03}`); each Dashboard export lists `<fixture>-accessibility5-{detailed,compact,rows}-lower` for dashFresh, dashNear, dashOver, dashAllBought.

## Screenshots I looked at
- typedCost light-01 (attempt 1): matches. "abc", error "Enter an amount like 24.99", button label "Enter the total cost" (disabled green), keyboard below.
- typedCost accessibility5-01 and -02 (attempt 1): the field and the full error ("Enter an amount like 24.99", "Enter an amount under $1,000,000") are visible, but the button label is under the keyboard. NOT meeting "each invalid frame shows both" at accessibility5.
- typedCost accessibility5-01 and -02 (attempts 2, 3): worse (scrolled to the top, keyboard still up, error hidden). Not kept.
- dashFresh accessibility5 detailed-lower (card "Tommy D." with ITEMS/BOUGHT visible) and rows-lower (rows Tommy D., Jordan Sample): good.
- Not looked at: typedCost light-02/03, all dark and accessibility5-dark typedCost frames, accessibility5 -03, compact-lower for dashFresh, and all dashNear, dashOver, dashAllBought lower frames (names only checked in manifests).

## Deviations / Not done or partial
- Accessibility5 typedCost frames 01 and 02 do not show the button label: with the keyboard up (numeric pad has no dismiss key) the field, error and label do not fit above the keyboard. Two keyboard-dismiss attempts failed (stuck rule, 3 attempts reached). The code was then reverted to the attempt-1 behaviour. That final reverted code was compiled (the Dashboard runs built the UI test target) but the typedCost pack was not re-run with it; the attempt-1 exports (`/tmp/p2-typed-export`, `/tmp/p2-typed-export2` is attempt 2) show its output. The `/tmp/p2-typed-export3` manifest is from attempt 3 code. Suggested follow-up: at a5 take the error frame via a mode that hides the keyboard (e.g. `-uiTestDisableKeyboard`-style launch arg would be production code) or accept the limit.
- `scripts/verify.sh` was not re-run after the last typedCost edit.
- Light-only matrix not run (only the full matrix, as asked).

## Addendum: coordinator's drag-to-dismiss attempt (one attempt)
- Code: after the error was revealed at accessibility5, `swipeDown` on `buy.sheet` (relying on `.scrollDismissesKeyboard(.interactively)`), wait for no keyboard (5s), swipe up until `buy.submit` is hittable, step back one swipe if the error was pushed out.
- Run: `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_typedCost`: `run 1: pass, 1 passed, 0 failed, 0 skipped, 231s`, bundle `/tmp/ct-ui-results-Screenshots-1796496742-1.xcresult`, export `/tmp/p2-typed-export4` (manifest.json there).
- Result (opened accessibility5-01 and -02): both frames show the sheet scrolled to the top (title, item, Quantity) with the numeric keyboard still up; the field and error are only blurred under the keyboard and the button label is not visible. Worse than attempt 1. Likely cause: the first loop line scrolls to the top because the field under the keyboard is not hittable, and `submit.isHittable` answers true under the keyboard (as BuySheetScreen.typeCost notes), so the later loops do not move; the keyboard also stayed.
- Stopped per instruction. The code was set back to the attempt-1 behaviour (field and error visible, label under the keyboard) with a comment; that code was compiled and `scripts/verify.sh` ended `=== verify: OK ===` (257s total), but the typedCost pack was not re-run with the reverted code (its output is the attempt-1 export).
- Limit: at accessibility5, frames 01 and 02 show error but not the label. Light, dark frames show both (light-01 opened; dark not opened).
