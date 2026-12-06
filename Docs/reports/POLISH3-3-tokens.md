# POLISH3-3: dark open segments and the dimmed submit label (R5, R9)

Commit `bb82e94`. Solo path (implementer), convention-reviewer pass. No acceptance review (solo path).

## R5: dark `openSegment`

Surfaces read from the token table: card `#1E2E2A`, page `#0F1A17` (match the prompt).

| Value | On card `#1E2E2A` | On page `#0F1A17` |
|---|---|---|
| Old `#3D5750` | 1.81:1 | 2.27:1 |
| New `#567B71` | 3.02:1 | 3.78:1 |

- POLISH2's 1.81 was the card figure. The design chat's 1.3:1 could not be reproduced against either surface (1.27:1 was the old `border` token `#2C3F3A` before POLISH2), so I cannot say which surface they used.
- `#567B71` is the same hue, HSL lightness 0.29 to 0.41, the smallest step reaching 3:1 on the card. The filled "bought" segment (dark `#5BB79B`) is 5.87:1 on the card and 7.36:1 on the page, so the open segment is 1.95:1 against the filled one (was 3.25:1). **I did not settle below 3:1, but the open segments are now closer to the filled ones than to the card.** They are still dimmer, less bright and less saturated. If they read too loud, 3:1 has to be given up; that is a design call.
- Light mode unchanged (`#E2E2E2`). Files: `ThemeTokenTable.swift`, `AppColors.swift` (comment), the `openSegmentColor` colorset (dark channels 0x56, 0x7B, 0x71), tests `OpenSegmentTokenTests`, `ThemeTestSupport` (R5 comments; expectations changed only to the new hex). New test `reachesNonTextContrast`: at least 3:1 on card and page, at least 2.0 contrast points below the filled segment on the card and darker than it. No test was weakened.

## R9: dimmed submit label

- Every use of `dimmed: true`: exactly one, `RecordPurchaseQuickSheet.swift:273`, `PrimaryButtonStyle(dimmed: !model.canTapRecord)`. Same pattern, so the shared style was fixed (`AppButtonStyles.swift`).
- Old: the whole button, label included, at 0.5 opacity. Label against the blended fill: light 2.62 (over page) and 2.59 (over card), dark 2.47 and 2.57.
- New: only the fill fades, through `PrimaryButtonDimTable` (0.75 light, 0.85 dark); the label is full strength; the button stays tappable (no hit-test change); the label stays "Enter the total cost" until valid. A truly disabled button (while submitting) still dims whole.

| Mode | Over page | Over card |
|---|---|---|
| Light | 4.90 | 4.77 |
| Dark | 4.68 | 4.86 |

(I could not tell which surface the sheet button sits on, so both are given. The convention reviewer recomputed 4.80 light over white, 4.94 over `#F7F7F7`, 4.68 and 4.87 dark; all at least 4.5.)
- Test `PrimaryButtonDimmedTests`: contrast of the dimmed label against the dimmed fill from the actual tokens, both modes, both surfaces, at least 4.5:1; opacity below 1; scan that the style does not dim the whole button or touch hit testing.

## Commands and raw output (implementer; no code changed after)

```
scripts/build.sh      ** BUILD SUCCEEDED **
scripts/verify.sh     Test run with 6808 tests in 618 suites passed after 104.618 seconds with 1 known issue.
                      === verify: OK ===   (273 s)
scripts/ui-test.sh Full --only ListDetailPurchaseUITests    9 tests  --- overall: pass ---
```

## Deviations

- The new tests were not run red before the change (the implementer said so).
- **The dim is mild.** Holding 4.5:1 with a full-strength label needs a fill opacity of about 0.75 (light) and 0.85 (dark), so the dimmed button is only slightly paler than the active one. This is the strongest dim that meets the bar; whether it still reads as "not ready" is a design call.
- A pressed dimmed button now fades whole to 0.85 (label included); before it was always 0.5.
- The scan test `styleDimsFillOnly` matches source text and is brittle to reformatting (existing repo pattern).
- `PrimaryButtonDimTable` lives in `AppButtonStyles.swift`; `AppButtonSpec.swift` untouched.

## Not done or partial

- Measured from tokens by calculation and unit test; no pixel measurement. I looked at the Near dark Detailed frame (normal size): the open segments read clearly but are distinctly quieter than the bought ones. I did not open a frame with the dimmed button in either mode that shows the new fill clearly (the typedCost accessibility 5 frames hide it under the keyboard).
- `ListDetailPurchaseLargeTextUITests` was not rerun after this commit; its last run (6 of 6) was before it and this story does not touch layout.
