# DSH1b-S2: money pairs never split across lines

Solo mode. Decision 7 of spec 01 section 12: "$X of $Y" must not split; use non-breaking spaces.

## What changed
- New `DesignSystem/Components/NonBreakingText.swift`: `joined(...)` (U+00A0) and `spoken(_)` (U+00A0 and U+202F back to spaces).
- New `Features/Dashboard/ViewState/DashboardCardWords.swift`: the drawn pairs of the Detailed card ("of $300.00", "8 of 12", "Bought 8", "Open 4"). `DashboardCardView` uses it (Items/Bought/Spent figures sub lines, the progress row, the legend).
- Design choice: the model types keep the plain strings and gain a drawn twin, so VoiceOver and every existing text contract are unchanged and no existing test needed an edit.
  - `DashboardSentence`: `headline`/`supporting` stay plain; new `displayHeadline`/`displaySupporting` hold U+00A0 in "$X left", "$S of $T", "$X over". The builder writes the non-breaking form once; a custom init derives the plain fields with `spoken`. `DashboardHeaderView` draws the display fields and still reads the plain ones (VoiceOver label).
  - `StatCellState`: `subLine` plain, new `displaySubLine` ("of $T", "over $T" joined). `StatCell` draws `displaySubLine` and now has `fixedSize(horizontal: true)` on it so a pair that cannot break keeps the width it needs (the header already chooses a layout in which cells fit).
  - `TagState`: `text` plain, new `displayText` ("Over by $X" fully joined). `Tag` draws `displayText`; `accessibilityLabel` is the plain text.
  - `DashboardEntryMeta.line` (Compact and Rows meta line, drawn only; the accessibility value is built elsewhere with ordinary spaces): "n of m" and "$S of $L" joined; " bought" and the middle dot stay ordinary break points.
- What may still break: between pairs (before "bought", at the middle dot, after "spent", before "over budget for NAME"), by design.

## Tests (first, red)
New `DashboardNonBreakingTests` (13 tests): helper; sentence rules 7, 6, 4 and 4b display strings; plain strings contain no U+00A0 and `spoken(display) == plain`; a pair-free sentence is unchanged; budget cell display vs plain sub lines and the accessibility label (reads "Budget, -$160.00, over $1,000.00, Over budget"); Over by tag display vs plain and label; meta line with and without a limit; Detailed card words; spoken card value and hint unchanged. A regex helper fails any ordinary space between an amount and of/left/over (either order) or in "n of m".
Red: `scripts/test.sh` -> `--- xcodebuild exit status: 65 --- tests: 0 passed` (no `NonBreakingText`, `displayHeadline`, ...).

UI check: `DashboardStatCellLayoutUITests.testDSH4_statCells_budgetPairIsNotSplitAtDefaultTextSize` (dashOver, default size): the BUDGET cell is as tall as BOUGHT (they share label, value and one sub line), so "over $1,000.00" is on one line; it also asserts the label reads "over $1,000.00" with an ordinary space. The UI test was NOT shown red: the plans cannot run one test and I wrote it after the fix; the failure before the fix is documented by the S1 dashOver screenshot (the sub line broke after "over", the cell about 57pt taller). Why only the cell and not the meta line: the Compact and Rows meta line is hidden from the accessibility tree (one element per entry), so no frame or label query can see it; unit coverage of `DashboardEntryMeta.line` is what pins it.

## Results (raw)
```
scripts/build.sh            -> ** BUILD SUCCEEDED **
scripts/test.sh             -> --- xcodebuild exit status: 0 ---
                               --- tests: 5979 passed, 0 failed, 0 skipped ---
scripts/ui-test.sh Smoke    -> run 1: pass, 1 passed, 0 failed, 0 skipped, 29s, exit 0
scripts/ui-test.sh Dashboard -> run 1: pass, 56 passed, 0 failed, 1 skipped, 839s, exit 0
```
(Dashboard was run here too, because the new UI test and the StatCell `fixedSize` change touch layout; it covers the header, pill layout and stat-cell layout classes after S1 and S2. An earlier Dashboard run was killed by my own `pkill`, exit 143, no tests ran, and was rerun.) The 1 skipped is the E2E empty-user test (no registration code).

## Existing tests edited
None.

## Deviations
- Display twins instead of NBSP in the stored strings (reason above: zero churn on about 40 existing plain-text assertions and on the VoiceOver labels).
- `StatCell` sub line is `fixedSize(horizontal: true)`: at extreme widths a cell could in principle outgrow the screen; the stat-cell layout tests at default size and accessibility5 pass.

## Not done or partial
- No screenshot taken for S2 alone; the after-S2 look is covered by the post-S3 screenshot pack.
- The meta line pair is not covered by any UI test (not observable), only by unit tests.
- Non-Latin or localized money formats that already contain U+00A0 or U+202F (for example "15,50 €") are turned into ordinary spaces in the plain fields by `spoken`; drawn strings keep them. Only en_US is covered by tests; the app uses USD today.
