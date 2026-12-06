# POLISH2-2: screenshot pack gaps (R1, R6), test code only

Solo path (implementer), convention-reviewer: no hard blocks, 4 warnings (see below). Details and attempt log: `POLISH2-2-implementation.md`.

## What changed

- `ListDetailPurchaseScreenshotPackUITests.swift`, `testScreenshotPack_typedCost`: three frames per mode instead of five copies of "20": `-01` "abc" with the error "Enter an amount like 24.99" and the button "Enter the total cost"; `-02` "1000000" with "Enter an amount under $1,000,000" and the same label; `-03` a valid amount. The app shows the error only after a tap on the invalid submit button (as LST-25), so the pack types the text and taps submit once.
- `DashboardScreenshotPackCase.swift`: for the accessibility5 variants (Detailed, Compact, Rows) one extra scrolled frame `<fixture>-accessibility5-<density>-lower`. It swipes up (at most 6) until a card or row is on screen and stops when the last entry stops moving (speed B early-stop). Light only unless `CT_SCREENSHOT_MATRIX=full`. This is the shared base class of the four dashboard pack classes (Fresh, Near, Over, AllBought), so every dashboard fixture gets these frames at accessibility5; no other pack changed.
- `Docs/process/ui-test-conventions.md`: one paragraph naming the new frames (convention-reviewer warning 2).

## Commands and raw results

- `scripts/verify.sh`: `=== verify: OK ===` (257s total, after the last code change).
- `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_typedCost` (final code, orchestrator run): `--- overall: pass ---`, `result file: build/ui-test-results/134259ea2a-Screenshots-20261205-140114.txt`, bundle `/tmp/ct-ui-results-Screenshots-1796497274-1.xcresult`.
- Dashboard packs, one `--only` per class, each `run 1: pass, 1 passed, 0 failed` / `overall: pass`: `DashboardScreenshotPackUITests`, `DashboardNearScreenshotPackUITests`, `DashboardOverScreenshotPackUITests`, `DashboardAllBoughtScreenshotPackUITests` (bundles `/tmp/ct-ui-results-Screenshots-1796496143-1`, `-1796496282-1`, `-1796496418-1`, `-1796496562-1`).

## Zip and manifest

No script in the repo makes a zip; `scripts/ui-test.sh` leaves an xcresult bundle. Attachments and `manifest.json` were exported with `xcrun xcresulttool export attachments`. Final typedCost export: `/tmp/p2-typed-final/manifest.json` lists 12 names (light, dark, accessibility5, accessibility5-dark, each 01, 02, 03). The four dashboard exports (`/tmp/p2-d1-export` to `/tmp/p2-d4-export`) list `<fixture>-accessibility5-{detailed,compact,rows}-lower` for each fixture. These are /tmp paths, not a durable zip.

## Screenshots looked at

Looked at: typedCost light-01 (error, "abc" and label together: good), light-02 ("1000000", error "Enter an amount under $1,000,000" and the dimmed "Enter the total cost" button visible: good), accessibility5-01 (final code), dashFresh accessibility5 detailed-lower (Tommy D. card) and rows-lower (two rows): good.
Not looked at: the dark and accessibility5-dark typedCost frames, accessibility5-02 and -03, dashFresh compact-lower, all dashNear, dashOver and dashAllBought `-lower` frames (names checked in manifests only).

## Deviations

- Shared base class: all four dashboard packs gain the `-lower` frames (full matrix only).
- Attachment `-lower` is an addition to the naming scheme; documented in `ui-test-conventions.md`.

## Not done or partial

- **Partial:** at accessibility5 the "abc" and "1000000" frames (-01, -02, light and dark) show the field and the whole error, but the button label "Enter the total cost" is under the numeric keyboard. The keyboard cannot be dismissed from the test (the number pad has no dismiss key; a drag-down and a tap on the title both failed, three attempts plus one extra approach). Showing both would need a production or launch-flag hook, left as a decision for Brian. At normal sizes both frames show error and label.
- Minor review notes left: a 147-character header comment line and near-duplicate `showCostAndError` / `scrollToCost` helpers in the pack file.
- The zip is not produced by any script in the repo; see above.
