# DSH1b-S3: tag radius 10, "Over by $X" copy check, accepted-contrast tests

Solo mode. Spec 01 section 12 decision 9.

## What changed
- `Tag` draws with `Tag.cornerRadius = AppRadius.tag` (10), no longer `AppRadius.pill` (8). The token `AppRadius.tag` already existed (value 10), so no token was added; its doc comment and the `pill` comment in `AppRadius.swift` now say what each is for. The countdown pill stays at `AppRadius.pill` (8), as the design language says (pills 8, tags 10).
- Copy: the tag already read "Over by $X" everywhere (`TagState.overBy`, and the budget card's "Over by"). `git grep` for `" over"` forms in code, tests, UI tests and the spec found no tag with the old "$X over" form. The remaining "over" strings are not tags and are intended: the header sentence "You're $X over budget for NAME" and the BUDGET cell sub line "over $T" (spec rule 4 and cell 3.4; DSH-4 quotes "Over by tag" and "You're $X over budget"). Nothing to change; new test `overByCopy` pins it.
- New `TagRadiusAndContrastTests` (written first, red: compile error, no `Tag.cornerRadius`): radius is the token and 10; `Tag.swift` source uses `AppRadius.tag` and not `AppRadius.pill`; text on the warn tag and on the warn stat cell (words and number) at least 4.5:1 light and dark with the real token values; the warn tag and cell share the gold tint; Indigo dark at least 4.5; own-list initial dark at least 3.0 (with the large-text assertion: the initial's role is 22pt, weight 800); every hue at least 3.0 in both modes; copy test.

## Measured (computed from the real tokens, none failed, no token was touched)
| Pair | Light | Dark |
| --- | --- | --- |
| text on warn fill (gold 30% over surface: #F3E8CF light, #595C3D dark) | 12.12 | 5.81 |
| text on alert fill (cranberry 16%) | 11.57 | 9.51 |
| Indigo initial on its 16% tint | 5.98 | 4.57 |
| own-list (brand green) initial on its 16% tint | 7.37 | 3.73 |
Floors asserted: 4.5, 4.5, 4.5, 3.0 respectively, not exact values.

## Existing tests edited
- `TagStateTests.geometry`: was "24pt tall with an 8pt radius" and asserted `AppRadius.pill == 8` (which was how it pinned the tag radius, since the tag used the pill token). Now asserts `Tag.cornerRadius == 10`, title updated. Reason: decision 9, the tag is 10. `AppSizeTokenTests` already pinned `pill == 8` and `tag == 10` and is unchanged.

## Results (raw)
```
scripts/build.sh               -> ** BUILD SUCCEEDED **
scripts/test.sh                -> --- xcodebuild exit status: 0 ---
                                  --- tests: 5988 passed, 0 failed, 0 skipped ---
scripts/ui-test.sh Smoke       -> run 1: pass, 1 passed, 0 failed, 0 skipped, 27s, exit 0
scripts/ui-test.sh Dashboard   -> run 1: pass, 56 passed, 0 failed, 1 skipped, 839s, exit 0
scripts/ui-test.sh Full        -> run 1: pass, 60 passed, 0 failed, 2 skipped, 913s, exit 0
scripts/ui-test.sh Screenshots -> run 1: pass, 4 passed, 0 failed, 0 skipped, 727s, exit 0
scripts/ui-test.sh Dashboard --repeat 3:
run 1: pass, 56 passed, 0 failed, 1 skipped, 843s, exit 0
run 2: pass, 56 passed, 0 failed, 1 skipped, 835s, exit 0
run 3: pass, 56 passed, 0 failed, 1 skipped, 832s, exit 0
--- ui test plan Dashboard: 3 run(s), 2513s wall ---
--- overall: pass ---
scripts/verify.sh              -> === verify: unit tests === --- tests: 5988 passed, 0 failed, 0 skipped ---
                                  === verify: ui smoke === run 1: pass, 1 passed, 0 failed, 0 skipped, 24s, exit 0
                                  === test-release.sh: 92 passed, 0 failed === test-destination.sh: 17 passed === test-sim-lock.sh: 13 passed
                                  === verify: OK ===   (169s total)
```
Skipped: the E2E empty-user test (no registration code; also one more E2E write test in Full). E2E lane not run. No flakes: nothing passed on retry. The pre-existing header UI tests, `DashboardPillLayoutUITests` and the stat-cell layout tests were not changed or loosened and pass (S1 and S2 runs too).

## Screenshots (viewed; exported to `.../scratchpad/s3shots`, not committed)
- dashOver light, Detailed: green gradient header with rounded bottom; pill, plus circle, greeting, sentence, "Over budget" chip, three cells readable. The snowflake is faint at the top right and runs under the end of the word "for"; words stay legible (tested at 6.1:1 or more even with the motif under them). The BUDGET cell now shows "over $1,000.00" on one line, all three cells are the same height (before S2 it broke after "over"). Tags: "Near limit" (gold tint) and "Over by $30.00" (cranberry tint) have the visibly rounder 10pt corners. Detailed legend "Bought 8 / Open 4" and "8 of 12" fine.
- dashOver dark, Compact: tinted dark green header, light words, dark pill and plus circle (the circle separates from the header by a thin border; low edge contrast, the green plus on it is clear), tinted cells readable. Compact meta line "8 of 12 bought ·" then "$560.00 of $600.00" on the next line: each pair stays whole. Minor cosmetic point: the middle dot is left at the end of line one when the money pair wraps; not a split pair, not changed.
- dashOver accessibility5, Detailed: plus button top right with the snowflake partly behind it, pill on its own row wrapped at spaces, greeting, then the sentence headline at huge size: "$30.00 over" stays together on one line, "budget for / Jordan / Sample" follow. The header is very tall as accepted in decision 6. No overlap of text with controls; the snowflake sits behind the plus button only.
- Not viewed one by one: the other fixtures, Rows density, the dark accessibility5 and light accessibility5 Compact images.

## Deviations
- No new radius token (it existed). `Tag.cornerRadius` is a static on the view so a test can pin it.
- The Dashboard plan ran four times in this package (S2 once, S3 once, plus the repeat of 3), because the plans cannot run a single test.

## Not done or partial
- The Rows density and the other fixtures were exported but not inspected.
- E2E lane not run; the DSH-9 E2E test skipped (no registration code).
- Dark plus circle edge contrast not asserted (see S1 report).
- The TH1 contrast report test (`ThemeContrastReportTests`) does not list the header gradient pairs; they are in `HeaderGradientSpecTests`.
