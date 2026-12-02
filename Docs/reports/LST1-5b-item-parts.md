# LST1-5b: item parts (pill, priority bars, group header, toast)

Branch `feat/lst1-list-detail`. Solo path: one implementer wrote the tests, implemented and looped build and test; convention-reviewer passed (no hard blocks, 8 warnings and one overclaiming test, all fixed). Plan: `Docs/reports/LST1-5-gate1.md` part 5b. Contract CONFORMANT, revision 51. No API models or networking. Nothing is wired to a screen (LST1-6).

## What changed

- `ItemStatePill` (+ `ItemStatePillState`): from `ListItemPill`. Partial: outlined, no icon, "n of m bought". Bought by you: bought tint, check. Already bought: neutral, check. Surprise: dashed outline, `MetricColor.surprise` tint, sparkle and the word, never a person hue. Wrapped: cocoa tint, gift icon. Gifted: gold fill, check, dark label. Radius 8, one VoiceOver element reading the words.
- `PriorityBars` and `PriorityLabel` (+ `PriorityBarsState`): three capsules in the person hue, scaled by one `@ScaledMetric` ratio, paired with the word ("High priority").
- `ListGroupHeader` (+ `ListGroupHeaderState`, `ListGroupHeaderLayout`): 24pt tile, uppercase label with count ("STILL TO BUY · 3"), optional note, heading trait, trailing accessory slot, stacked under the heading at accessibility sizes. Identifiers `list.group.open|bought|surprises|items`. Flat group shows no count (blind lists never see counts) and the gift icon.
- `ToastView`, `ToastPresenter`, `ToastState` and the `.toast(presenter)` modifier (DesignSystem/Components): `@MainActor @Observable`, 2 s through an injected `ToastSleeping`, structured `Task` (no GCD or Combine); a newer toast replaces the older one and a stale timer cannot clear it; blank messages ignored; VoiceOver announcement; bottom overlay (content and scroll position never move); Reduce Motion gives a 0.15 s fade.
- Tokens added to `DesignSystem/Spacing/AppRadius.swift` (additions only): `AppSize.groupTile` 24, `pillOutlineWidth` 1, `pillDashPattern` [4, 3], `priorityBarWidth` 4, `priorityBarGap` 2, `priorityBarShort|Medium|Tall` 8, 12, 16, and `AppRadius.groupTile` 8.
- Previews: light, dark and `.accessibility5` for every view; the pill gallery shows all six cases, headers all four kinds, priority high, medium and low, toast three plus a "presented" preview.
- Tests: `ItemStatePillStateTests`, `PriorityBarsStateTests`, `ListGroupHeaderStateTests`, `ItemPartsSourceScanTests`, `ToastPresenterTests` (with `ManualToastSleeper` and `UncancellableToastSleeper`), `ItemPartsContrastTests`, `ItemPartsTokenTests`.

## Commands and raw output

Red (implementer): first error from `xcrun xcresulttool get build-results`: `Cannot find type 'ToastSleeping' in scope` (`ManualToastSleeper.swift:11`).

After the review fixes, `scripts/test.sh` (implementer): `6261 passed, 0 failed, 0 skipped`.

`scripts/verify.sh` (implementer's pasted summary, after the fixes):

```
   0s  derived spec
   9s  build
  13s  configuration check
  98s  unit tests
  25s  ui smoke
   5s  TrackerAPI package tests
   0s  import audit
  11s  release script tests
   1s  destination script tests
   8s  simulator lock script tests
 171s  total
=== verify: OK ===
```

Loops: three build and test runs in the first pass (a main-actor default-value error, then a hand-built card flagged by `SurfaceSourceScanTests` and a bare-number match in the implementer's own scan), then one failure in the second pass's new scan (regex matched an array); no stuck-detector hit.

## Deviations

- The `swiftui-expert-skill` was not invoked: the Skill tool was not available to the implementer and a hook blocked reading `.claude/`. Existing component patterns were followed instead. CLAUDE.md requires the skill for SwiftUI work, so this is a process deviation (same as 5a).
- Gifted label is `text` in light mode and `backgroundPrimary` in dark mode (light `text` on dark-mode gold would be about 1.3:1). Spec 5.3 says "gold fill behind dark text" and design language 3.4 says gold only as a fill behind dark text, so this follows the doc over the generic "pill text is always `text`" line. Pinned by a test; to note for the design chat.
- Partial pill has no icon (spec gives none; the outline and words carry it).
- Muted text colour (`textMuted`, the design language `text2` role) is used for the priority word, group label and note, and the partial outline; the spec names no other colour.
- Group tile radius is 8 (`AppRadius.groupTile`): design language says "icon tiles 13", but 13 on a 24pt tile would be a circle. To raise with the design chat.
- `ItemStatePillState` and `PriorityBarsState` are not `nonisolated` (they read main-actor tokens); `ListGroupHeaderState` is.
- Contrast tests are new suites, not rows in `ThemeContrastPairTests` (as in 5a). Empty priority bars are a decorative track; they are not asserted at 3:1 against the surface, filled versus empty bars are asserted at 3:1 for all eight hues, and the word carries the priority.
- `ToastPresenter.awaitDismissal()` is production code kept as a commented test seam.
- No test from before this story was edited.

## Not done or partial

- Nothing was rendered or screenshotted: pill sizing, the dashed outline, bar proportions, group header layout with the accessory, toast position and appearance at the largest size are unverified. The acceptance-reviewer's single visual check is planned at the end of 5c.
- Not verified: the overlay toast above the tab bar in a real `TabView`, the VoiceOver announcement, and the live 2 s sleeper. Where the presenter lives (environment or per screen) is left to LST1-6.
- The toast fill versus page-background pair is asserted at 3:1 only.
- Parts 5c is not started. Acceptance-reviewer not run (solo path).
