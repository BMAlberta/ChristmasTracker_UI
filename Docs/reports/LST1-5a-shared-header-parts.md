# LST1-5a: shared header parts (icons, strong tint, tones, extracted header views)

Branch `feat/lst1-list-detail`. Solo path: one implementer wrote the tests, implemented and looped build and test; convention-reviewer passed (no hard blocks, 4 warnings, all fixed). Plan: `Docs/reports/LST1-5-gate1.md` part 5a. Contract CONFORMANT, revision 51. No API models or networking.

## What changed

- `AppIcons`: added `back`, `menu`, `surprise`, `check`, `cart`, `edit`, `archive`, `leave`, `gallery`, `members`, `byYou`. `members` is the same symbol as `coOwner` and `byYou` as `viewer` (pinned as aliases in `AppIconsListDetailTests`).
- Stronger metric tint: `ThemeTint.metricStrong(_ mode:)` (0.26 light, 0.22 dark), `MetricColor.strongTintPair` and `strongNumberPair` (number mixed 30% toward text), `StatStrength { standard, strong }`; `StatCellState` gains `strength`, `fillPair`, `numberPair`; `StatCell` uses them. Warn and alert cells ignore strength.
- Tones: `TagTone` gains `.calm` and `.neutral`; `TagState.archived` (clock) and `TagState.allBought` (calm). Mapper `Features/Lists/ViewState/ListDetailToneMapping.swift` (`ListDetailTone.tagTone`, `.iconName`, `ListDetailChip.tagState`): sentence icons are `.none` calm, `.neutral` clock, warn and alert as the Dashboard.
- Extraction: new `DesignSystem/Components/HeaderBackground.swift` and `HeaderSentenceView.swift` (with pure `HeaderSentenceLabel.make`); `DashboardHeaderView` uses them and no longer declares the private copies; `DashboardSentence+Header.swift` supplies `chipTag` (old warn/alert mapping). Convention reviewer verified equivalence by `git diff` (gradient, snowflake, offsets, accessibility structure, identifier `dashboard.sentence`, chip mapping).
- Snowflake rotation and size are now named constants (`motifRotation` 15, `motifSize` `AppSpacing.xxxl * 3`) citing the DSH1b handoff and open design decision 3.
- Previews: light, dark and largest-text for the new views; strong StatCell light, dark and largest text.

## Commands and raw output

Red (implementer): first error from `xcrun xcresulttool get build-results`: `Type 'AppIcons' has no member 'back'`.

After the review fixes, `scripts/test.sh` (implementer): `6205 passed, 0 failed, 0 skipped`.

`scripts/verify.sh` (implementer's pasted tail, run after the fixes):

```
  14s  configuration check
 100s  unit tests
  24s  ui smoke
   5s  TrackerAPI package tests
   0s  import audit
  12s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
 173s  total
=== verify: OK ===
```

Measured contrast (`CONTRASTLST1A` log lines, light / dark): bought strong number 5.27 / 4.88; spent strong number 5.77 / 5.08; text on bought strong cell 10.16 / 7.91; text on spent strong cell 9.88 / 7.73; text on calm tag 12.49 / 9.62; text on neutral tag 12.87 / 13.15. Tests assert at least 3:1 for the strong numbers and 4.5:1 for the rest; all numbers also measure above 4.5.

## Deviations

- Existing tests edited (2): `AppIconsTests.swift` `allList` (28 names, 28 unique names, 26 unique symbols because of the two aliases) and `ToneColorTests.swift` `printTable` (row count after `TagTone` grew from 3 to 5). Reviewer: justified, not weakened. No Dashboard test edited.
- The Dashboard header skeleton was not extracted (tied to its three cells and `dashboard.loading`); skeletons are 5c.
- Design defaults the spec does not state: a no-tone sentence uses the calm icon (Dashboard consistency, spec names no gift icon for sentences) and a neutral one the clock. A neutral tag always uses the clock icon.
- Calm tag fill is the existing 12% bought tint, not a new opacity.
- The `swiftui-expert-skill` was not invoked (the Skill tool was not available to the implementer); existing component patterns were followed. CLAUDE.md requires the skill for SwiftUI work, so this is a process deviation.
- The numeric `.padding(`/`.frame(` scan skips everything after `#Preview` (the HeaderBackground preview uses `.frame(height: 220)`); this is the one disclosed exception.

## Not done or partial

- Nothing was rendered or screenshotted. The look of the strong cells, the calm and neutral tags, the extracted header views and the largest Dynamic Type size is unverified; the acceptance-reviewer's single visual check is planned at the end of 5c.
- The strong-number contrast threshold is asserted at 3:1 (large bold text); weight is not checked by the test, though all measured values exceed 4.5.
- No test drives `StatCellState.amount` with `strength` (the factory does not take it).
- Contrast tests are new suites rather than rows in the catalog-based `ThemeContrastPairTests` table.
- Parts 5b and 5c are not started. Acceptance-reviewer not run (solo path).
