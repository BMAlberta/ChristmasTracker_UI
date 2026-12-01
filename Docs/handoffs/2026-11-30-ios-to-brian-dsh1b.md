# iOS handoff to Brian, 2026-11-30 (DSH1b package: Dashboard follow-ups)

Source: Docs/design/ios-spec-01-dashboard.md v2.2 section 12, items 2, 7 and 9. Branch `feat/dsh1b-dashboard-followups`, from main after the DSH1 merge. One commit per story. Nothing is pushed.

## Contract issues found

None. No networking or API model work.

## What changed

| Story | Commit | Result |
|---|---|---|
| DSH1b-0 | 88418d1 | Design docs v2.2 (your decisions on the DSH1 handoff, the full-error state). |
| S1 | 9d8f9c1 | `onPrimary` color token (light #FFFFFF, dark #0F1A17). Header is a brand-green gradient with rounded bottom and a snowflake motif at 16%, hidden from VoiceOver. In dark mode it is a tinted dark green with `text` words. Contrast tests at the worst gradient stop, with and without the motif. The sentence icon now uses the header word color in every tone. |
| S2 | 77a4fcb | Money pairs never split across lines ("$X of $Y", "$X left", "Over by $X", the meta line, the legend) using non-breaking spaces in the drawn strings only. VoiceOver strings keep ordinary spaces. The stat cell sub line is `fixedSize(horizontal: true)`. |
| S3 | 2c23833 | Tag radius 10 (was 8; the countdown pill stays 8). "Over by $X" was already used everywhere. Contrast tests: warn tag and cell 4.5, Indigo dark 4.5 (measures 4.57), own-list initial dark 3.0 as large text (measures 3.73), every hue initial 3.0. No token changed. |

Final figures on 2c23833: 5,988 unit tests pass; Dashboard plan 56 passed, 0 failed, 1 skipped (DSH-9, no registration code), three consecutive runs identical; Full 60 passed, 0 failed, 2 skipped; Screenshots 4 passed; `scripts/verify.sh` OK. The acceptance reviewer re-ran Screenshots and the Dashboard plan once each with the same results. The E2E plan was not run.

Gate 2: convention-reviewer and acceptance-reviewer both passed, no blocking findings.

## Decisions for the design chat

1. The light gradient is nearly flat: the top and bottom stops (primary, and primary 70% over text) are barely distinguishable. Widen the stops, or accept a near-solid green?
2. The dark plus button is a dark disc with a thin border on the tinted green; its edge is weak. Stronger border or a fill?
3. The snowflake is large (about 3 x xxxl) and crosses the end of the headline. Smaller, or moved higher?
4. The sentence icon now takes the header word color in every tone, so tone is carried by the words and the chip only. Confirm.
5. The Compact meta line breaks after the middle dot ("8 of 12 bought ·" over "$560.00 of $600.00"). Acceptable?
6. Interpretation made: in dark mode the header words use `text`, not on-primary, because on-primary on the dark green would be about 1.1:1.

## Anything the API team must do

Nothing. The per-list bought-by-you counts ask from the DSH1 handoff is unchanged.

## Open items

- Polish (non-blocking, from the convention review): comment the gradient shares (0.70, 0.30, 0.16) and the 16% motif with their spec source; name the 15 degree motif rotation and explain the snowflake size.
- Test follow-up: one parameterised test across several fixtures asserting the drawn Compact and Rows meta line equals the VoiceOver value after `NonBreakingText.spoken`. Today one fixture pins it, and a money pair someone forgets to mark non-breaking would not be caught.
- `testDSH4_statCells_budgetPairIsNotSplitAtDefaultTextSize` was written after the fix and was never shown red (the plans cannot run a single test). Its assertion (BUDGET cell height equals BOUGHT within 1pt) would fail on the old split layout by reasoning from the old screenshot. It relies on BOUGHT staying one sub-line tall.
- The Compact and Rows meta lines are hidden from the accessibility tree, so only unit tests cover their non-breaking spaces.
- Localised money formats that already contain U+00A0 or U+202F are flattened to ordinary spaces in the plain strings; only en_US is covered.
- Process: exported screenshot folders must be new and empty. `xcresulttool export attachments` reuses an existing manifest and produced a stale mapping in a non-empty folder.
- Next: ERR1 (one full-error state in DesignSystem; scan rule 4 changed once; all eight screens migrated), then List detail (spec 02).

## PROGRAM.md section 9 (one line)

DSH1b done 2026-11-30 (unpushed, `feat/dsh1b-dashboard-followups`, 4 commits): header gradient with snowflake and on-primary token, money pairs never split, tag radius 10 and contrast tests; Gate 2 passed, verify OK; design-chat questions on the gradient and plus button in the iOS handoff; ERR1 (full-error state) next, then List detail.
