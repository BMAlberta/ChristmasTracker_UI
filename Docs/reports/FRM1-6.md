# FRM1-6: Copy audit, screenshots, handoff

Branch `feat/frm1-forms`. Solo. Not committed, not pushed. `contract/` untouched. No production code or copy changed.

## What changed
- Screenshot packs (UI tests only, Screenshots plan, skipped in Full): `ChristmasTrackerUITests/FormsScreenshotPackCase.swift` (base: modes, capture loop, mode-aware openers), `CreateListScreenshotPackUITests` (ln1 to ln4), `EditListScreenshotPackUITests` (le1 to le3), `AddItemScreenshotPackUITests` (in1 to in6), `EditItemScreenshotPackUITests` (ie1, ie2). ln1 and in3 add a `-kb` frame with the keyboard up. in5 is one frame taken when the toast exists. Person hues are seeded by `-uiTestResetState` (`UITestPersonHueSeed`), which every launch passes.
- Plans: `Screenshots.xctestplan` and `Full.xctestplan` list the four new classes (`everyPackIsPinnedToTheScreenshotsPlan` scans for them).
- `Docs/process/ui-test-conventions.md`: thirteen to seventeen classes, pack notes.
- `Docs/reports/FRM1-2.md`: note that verify ended OK after commit 37f12d8.
- `Docs/handoffs/2026-12-07-ios-to-brian-frm1.md`: handoff, copy audit table, decisions, defects, index.
- `Docs/reports/FRM1-6-manifests/manifest.json` and `index.md`.
- Pack (not committed): `/tmp/frm1-pack` and `/tmp/frm1-pack.zip`, 214 PNGs plus `INDEX.md`.

## Commands and raw output
```
CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only CreateListScreenshotPackUITests --only EditListScreenshotPackUITests --only AddItemScreenshotPackUITests --only EditItemScreenshotPackUITests
run 1: pass, 15 passed, 0 failed, 0 skipped, 806s, exit 0, bundle /tmp/ct-ui-results-Screenshots-1796662071-1.xcresult
--- overall: pass ---
xcrun xcresulttool export attachments ... -> 214 PNG attachments (all 17 scenarios in all 4 modes)

scripts/verify.sh
--- tests: 7123 passed, 0 failed, 0 skipped ---
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  12s  build
  15s  configuration check
 137s  unit tests
  81s  ui smoke
   6s  TrackerAPI package tests
   1s  import audit
  12s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   1s  ui-test script tests
 273s  total
=== verify: OK ===
```
The packs passed on the first run (no stuck-detector attempts needed). The new test files were not run red first (a pack asserts nothing but reaching the state).

## Deviations
- The Screenshots plan and Full plan edits are outside the story's scoped list; they are required for the packs (pinned by a unit scan).
- `Docs/process/ui-test-conventions.md` edited (class count and pack notes).
- The packs take extra frames (`-kb`) beyond the spec's scenario list, to look at Done above the keyboard.
- Used `sed -i` once for the plan and doc edits, against the command habits.
- Pack kept in /tmp as for POLISH6 to 8.

## Not done or partial
- I opened 24 of 214 frames (listed in the handoff). The other 190 were not looked at; FRM-24 is only partly checked, and no accessibility audit was run on the forms.
- Defects were reported, not fixed (action bar over the focused field with the keyboard up, close circle clipped at accessibility5 on Create list, single-line name clipped at accessibility5, caps label inconsistency, "Price (optional)" placeholder with the purchase on).
- No flake check (`--repeat 5`) of the packs. VoiceOver not run. E2E lane skipped. FRM-11 untested. Fixture lane reserved.
- The copy audit lists differences only; nothing was decided or changed.
- `Docs/design/ios-spec-04-forms.md` and the other design doc edits are uncommitted and not staged.
