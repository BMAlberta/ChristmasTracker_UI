# LST1-5 Gate 1 addendum: tokens and components (split into 5a, 5b, 5c)

Parent: `Docs/reports/LST1-gate1.md`; audit section 3 (token and component gap) of `Docs/reports/LST1-0-data-feasibility.md`; spec 02 sections 3 to 5, 7 and 14; `Docs/design/ios-design-language.md`. Solo path for each part, one commit per part (the story is large, so it is split; the Gate 1 table row LST1-5 is replaced by 5a, 5b, 5c). Use the swiftui-expert-skill. No data logic and no screen wiring (LST1-6 wires). Views take the existing view-state types from LST1-2 to LST1-4 where they exist.

Common acceptance for every new view: tokens only (`AppColors`, `AppTextRole`/`AppTypography`, `AppSpacing`, `AppRadius`, `AppSize`, `AppIcons`, `MetricColor`); no raw colours, spacing, type or `systemImage:` strings for symbols that `AppIcons` provides; no `lineLimit` or `minimumScaleFactor` that truncates; Dynamic Type to the largest accessibility size; Reduce Motion honoured; 44pt targets; one VoiceOver element per row/pill with the spec's wording, decorative icons hidden; light, dark and large-type `#Preview`s; contrast rows added to `ThemeContrastPairTests` (or the existing contrast test table) for every new foreground/background pair at 4.5:1 (3:1 for large text and icons, as DSH1b did); source-scan tests in the existing style stay green. Nothing existing changes behaviour: Dashboard output stays pixel-for-behaviour identical (its tests stay green and unedited unless a private type is moved; disclose any edit).

## 5a: shared header parts

1. `AppIcons`: add `back` (chevron.left), `menu` (ellipsis), `surprise` (sparkles), `check` (checkmark), `cart` (cart), `edit` (pencil), `archive` (archivebox), `leave` (rectangle.portrait.and.arrow.right), `gallery` (square.grid.2x2), `members` (person.2), `byYou` (person); keep the existing names; update `AppIconsTests`. Verify each symbol exists (`UIImage(systemName:) != nil` in a test).
2. Stronger metric tint: `ThemeTint.metricStrong` (26% light, 22% dark); `StatCell`/`StatCellState` gain a `strength` (`.standard`, `.strong`); strong cells mix the number 30% toward `text`. Contrast rows for each metric colour (bought, spent) number-on-strong-tint, both modes.
3. Tones: `TagTone` gains `.calm` (green tint from `MetricColor.bought`, icon `AppIcons.calm`) and `.neutral`; `TagState` gains statics `archived` ("Archived", clock icon, neutral) and `allBought` ("All bought", calm). A pure mapper `ListDetailChip.tagState` and `ListDetailTone` to tone/icon lives next to the list-detail view-state (tests assert every chip text maps). Contrast rows.
4. Extract the private `DashboardHeaderBackground` and `DashboardSentenceView` (and the skeleton if cheap) from `DashboardHeaderView.swift` into shared `DesignSystem/Components` types (`HeaderBackground`, `HeaderSentenceView`) that take plain values (headline, supporting, tone/chip, icon), and make the Dashboard use them with unchanged output. `ListDetailTone` extends the sentence view's tone handling (calm, neutral).
5. `ListDetailHeaderView` is NOT built here (LST1-6).

## 5b: item parts

1. `ItemStatePill` (DesignSystem or Features/Lists/Components) from `ListItemPill`: partial outlined "n of m bought"; boughtByYou green tint with check; alreadyBought neutral with check; surprise dashed outline, sparkle and the word, using `MetricColor.surprise` (never a person hue); wrapped cocoa tint with gift icon (`MetricColor` wrap pair); gifted gold fill (`highlight`) with `text`. Pill text is always `text`; radius 8. Contrast rows for each.
2. `PriorityBars` (three capsules, person hue, scales with Dynamic Type via `@ScaledMetric`) and a `PriorityLabel` pairing bars with the word from `ListItemPriority`; accessibility label includes the word; never colour alone.
3. `ListGroupHeader`: icon tile (24pt), uppercase label with count ("STILL TO BUY · 3"), optional note ("NAME can't see these."), heading trait; optional trailing accessory slot (the item-view switch goes there in LST1-6).
4. `ToastView` and a small presenter modifier: short reversible-success message ("Purchase recorded"), about 2 s, above the tab bar, VoiceOver announcement, Reduce Motion safe, auto-dismiss via structured concurrency (no GCD, no Combine). Pure state type with tests.

## 5c: view mode and skeleton

1. `ListItemViewMode` (detailed, compact, gallery) with `ListItemViewModeStoring` (own UserDefaults key `list.itemViewMode`, own environment key, default detailed, tolerates a missing or garbage value), and the reset hook: confirm whether `LaunchStateResetting`/UI-test reset clears the Dashboard's `dashboard.viewMode`; clear the new key the same way and add a test.
2. Generalise `DashboardViewSwitch` into a generic `ViewModeSwitch<Mode>` (icons, labels, identifiers supplied by the caller; group label "Item view" for lists); the Dashboard keeps its identifiers and behaviour; add the list-detail instance with identifiers `list.itemView.detailed|compact|gallery`.
3. Skeletons: header skeleton (title block and sentence) and three group skeletons for list detail; busy accessibility label; static under Reduce Motion (also fix the old `SkeletonListCard` shimmer if trivial, else record it).
4. Gallery layout helper: two columns, one column at accessibility sizes (`AdaptiveGridItem` or equivalent), with a test on the column count rule.

## Process

For each part: implementer solo (tests first, red output pasted with the first compile error or failing assertion; then implementation; loop `scripts/build.sh` / `scripts/test.sh`; `scripts/verify.sh`), then convention-reviewer; for UI parts also render previews/snapshots through the existing screenshot or preview test lane if the repo has one (check `ui-test-conventions.md`) and have the acceptance-reviewer look at them once at the end of 5c (a single visual check across 5a to 5c). Each part ends with a report `Docs/reports/LST1-5a-*.md` and one commit.
