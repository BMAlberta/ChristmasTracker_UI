# DSH1-S5 red tests: densities, view switch, archived rows, text size audit

Branch feat/dsh1-dashboard, base HEAD 8c64924. Tests only; no production code touched. One commit.

## What was added or changed

| File | Kind | Purpose |
| --- | --- | --- |
| `ChristmasTrackerTests/Features/Dashboard/DashboardScreenModelViewModeTests.swift` | new, unit (Swift Testing) | model exposes `viewMode`, `setViewMode` writes through the store, restored mode is used on start, no fetch on change |
| `ChristmasTrackerUITests/DashboardDensityUITests.swift` | new | DSH-12 switch control, Compact and Rows per entry type, label/value/tag rules, sizes, grouping, persistence of Compact and Detailed |
| `ChristmasTrackerUITests/DashboardScrollKeptUITests.swift` | new | scroll position kept when the density changes |
| `ChristmasTrackerUITests/ArchivedListsUITests.swift` | new | archived screen in Rows style, privacy, grouping |
| `ChristmasTrackerUITests/DashboardStatCellLayoutUITests.swift` | new | SPENT value on one line at default size and at accessibility5 |
| `ChristmasTrackerUITests/DashboardAccessibilityUITests.swift` | rewritten | audit fixed (see below) plus 2 explicit layout tests |
| `ChristmasTrackerUITests/DashboardStateUITests.swift` | DSH-12 test reviewed and fixed | see below |
| `ChristmasTrackerUITests/DashboardScreenshotPackUITests.swift` | new | screenshot pack, own class |
| `ChristmasTrackerUITests/Pages/ArchivedListsScreen.swift` | new page object | |
| `ChristmasTrackerUITests/Pages/DashboardHomeScreen.swift` | edited | `Density`, `viewSwitch(_:)`, `selectedDensity`, `entry(id:in:)`, `select(_:)`, `screenFrame`, `scrollUntilHittable`, `areDisjoint` |
| `ChristmasTrackerUITests/UITestIdentifiers.swift` | edited | `Archived` (`archived.root`, `archived.row.<id>`). No other new identifiers were needed: `dashboard.viewSwitch*`, `.card`, `.row`, `.tag` already existed. |
| `Screenshots.xctestplan` (new), `xcscheme` (plan registered), `Dashboard.xctestplan` (4 new classes added), `Full.xctestplan` (new red classes and the pack skipped) | plans | |

The screenshot class is not selected by Smoke or Dashboard and is skipped in Full. Run it with `scripts/ui-test.sh Screenshots`; export PNGs with `xcrun xcresulttool export attachments --path <bundle printed by the script> --output-path <empty dir>`. Names: `<fixture>-<light|dark|accessibility5>-<detailed|compact|rows>`. Per fixture (dashFresh, dashNear, dashOver, dashAllBought): Detailed, Compact, Rows in light; Detailed in dark; Detailed at accessibility5 (20 launches; the full 36 was judged not worth it). A fixture with no shopping section has no switch, so its density is seeded by a first launch on `standard`, then a relaunch that keeps device state.

## Review of the existing tests

- **DSH-12 (`DashboardStateUITests`)**: it was weak in three ways, now fixed. (1) The Compact step only asserted `dashboard.card.<id>` exists, true in Detailed too, so a switch that did nothing passed; it now requires a smaller card, and a smaller row in Rows. (2) After relaunch it read `row.exists` with no wait. (3) The reset step did not prove Detailed again; it now compares the card height. Still skipped in Full (the implementer unskips).
- **DSH-14 audit**: cause of "Dynamic Type font sizes are unsupported": the `.dynamicType` audit looks at the system text size; `-uiTestDynamicType` sets the size inside the app with `.dynamicTypeSize`, which the audit cannot see, so it reports every font as unsupported. The launch option is the right mechanism (the only one the scripts allow). Fix: audit types are now `.textClipped, .hitRegion, .sufficientElementDescription, .trait`. With this change the two audit tests PASS on the current S4 build (see raw below), so they are no longer red; the assertions that they exist and are non-vacuous are the header/cells/section checks plus the audit itself. The real large text checks are the two new `...LayoutHoldsInEveryDensity` tests (header cells in bounds and disjoint, sentence above the cells, SPENT value on one line, plus button hittable, the three switches hittable at 44pt, every entry in Detailed/Compact/Rows inside the screen width, at least 44pt, ordered and not overlapping). I did not try `-UIPreferredContentSizeCategoryName` to bring `.dynamicType` back; it is an option for the implementer if wanted.

## Stat cell wrapping: approach and why

Frame check: the SPENT cell must be as tall as the BOUGHT cell (1pt tolerance). Cells are top aligned and size to content, and the other lines of the two cells are identical (one label line, one sub line), so equal heights hold exactly when the value is on one line. The cell is one accessibility element and its text is not queryable, so a line count cannot be read directly. A unit test on `lineLimit` or `minimumScaleFactor`, or a source scan, would pin one fix and pass a different fix that still wraps. This works for any fix (scaling, shorter format, reflow). It does not detect clipping; the audit's `.textClipped` does.

## Per-test red reasons (raw)

Unit (`scripts/test.sh`), tail:
```
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
WARNING: no tests ran
```
Compiler errors, all and only in `DashboardScreenModelViewModeTests.swift`:
```
error: extra argument 'viewModeStore' in call
error: value of type 'DashboardScreenModel' has no member 'viewMode'
error: value of type 'DashboardScreenModel' has no member 'setViewMode'
```
Caveat: the whole unit target (and so every UI plan run, which builds it) does not compile until the implementer adds `viewMode`, `setViewMode(_:)` and the `viewModeStore:` init parameter. To run the UI tests I moved that one file aside temporarily and put it back; it is in the commit. The 8 tests in that file therefore were not executed, only shown red by compile errors; a runtime red was not possible.

UI, run via `scripts/ui-test.sh Dashboard` with the plan temporarily narrowed (restored), build 8c64924 plus tests:

Run A (audit and stat cell classes):
```
run 1: fail, 3 passed, 4 failed, 0 skipped, 128s, exit 65
```
| Test | Result and reason |
| --- | --- |
| DashboardAccessibilityUITests testDSH14 ...LightPassesTheAudit, ...DarkPassesTheAudit, DashboardStatCellLayoutUITests ...cellsFitTheScreenAndDoNotOverlapAtDefaultTextSize | PASS (green guards on the S4 build) |
| DashboardStatCellLayoutUITests testDSH4_statCells_spentValueIsOnOneLineAtDefaultTextSize | red: `XCTAssertEqualWithAccuracy failed: ("126.33") is not equal to ("96.33") +/- ("1.0") - the SPENT cell is taller than the BOUGHT cell: its value wraps` (the defect) |
| testDSH14_statCells_spentValueStaysOnOneLineAtAccessibility5 | red: `("282.33") is not equal to ("264.0")` same cause at accessibility5 |
| DashboardAccessibilityUITests ...LightLayoutHoldsInEveryDensity, ...DarkLayoutHoldsInEveryDensity | red in that run: `detailed switch is missing at the largest text size`. I then reordered them so the header checks run first; they will now fail first on the SPENT wrap. Not re-run after the reorder. |

Run B (density, scroll, archived, DSH-12; after run B only assertion messages were edited, and the UI target compiled in the later runs):
```
run 1: fail, 3 passed, 14 failed, 0 skipped, 335s, exit 65
```
| Test | Reason |
| --- | --- |
| testDSH12_switch_threeIconButtonsWith44ptTargetsDistinctLabelsInTheShoppingHeader | `dashboard.viewSwitchDetailed is missing` (missing feature) |
| testDSH12_switch_exactlyOneSelectedAtATime | `compact did not become selected` (no switch) |
| testDSH12_densities_everyEntry..., ..._ownAndFollowing..., ..._viewerAndCoOwner..., ..._limitTags..., ..._compactIsSmaller..., ..._archivedLink..., testDSH12_rows_consecutiveRows..., testDSH12_persistence_compact... | the first `select(...)` fails: the switch does not exist (bare `XCTAssertTrue failed` in run B; messages added afterwards). The comparison assertions after it never ran, so their own red state is unverified until the switch exists. |
| testDSH12_scrollPositionIsKeptWhenTheDensityChanges | bare failure on `viewSwitchCompact.isHittable`. I added an explicit "is missing" check before it. The page did scroll by 120pt first, so the precondition is real. |
| testDSH12_viewSwitch_detailedToCompactToRows... (DashboardStateUITests) | switch missing |
| ArchivedListsUITests testArchived_rowsAreGroupedInOneCardLikeTheRowsDensity | red for the real reason: `the archived rows are separate cards (gap 8.0pt), not grouped rows` |
| ArchivedListsUITests testArchived_sameRowsAreUsedWhenTheDashboardIsInRowsDensity | switch missing |
| ArchivedListsUITests rowsAreOneElement..., showsNoTag..., tappingARowOpensListDetail | PASS (regression guards of today's behaviour; the S5 restyle must keep them) |

Run C (`scripts/ui-test.sh Screenshots`):
```
run 1: fail, 0 passed, 4 failed, 0 skipped, 212s, exit 65
testScreenshotPack_dashAllBought / dashFresh / dashNear / dashOver: XCTAssertTrue failed - could not seed compact
```
The Detailed light variant of each fixture ran and attached; the Compact variant fails because the switch does not exist. Expected red until S5. After S5 the pack must run green.

## Ambiguities in the spec (not guessed silently)

1. **Sign-out and the view mode.** The brief says the choice is "cleared at sign out". `DashboardSessionHygieneTests` (green, DSH-2) and the doc comment of `DashboardViewMode` pin the opposite: sign-out does NOT clear it (device preference), only `-uiTestResetState` does. Spec 5 only says "remembered on the device". I wrote no test for clearing at sign-out, and did not touch the existing test. The orchestrator must decide; if clearing is wanted, the hygiene tests and the DSH-2 decision change first.
2. **Model API names** for the view mode are not in any spec: I assumed `viewMode`, `setViewMode(_:)` and a trailing `viewModeStore: any DashboardViewModeStoring` init parameter (header of the unit test). A different shape is a one-place fix in `makeSUT`.
3. **Where the switch is when there is no SHOPPING FOR section** (all bought, viewer only, own only): spec puts the control only in that header, so those users cannot change density. Tests only require the switch when the section exists; the screenshot pack seeds the density another way. Needs a design decision.
4. **Compact and Rows contents**: the spec lists elements (avatar, name, meta line, tag or chevron, bar) but XCUITest cannot see them (the card is one element, drawn content hidden). Tests pin only what is observable: same label and value as Detailed, tag as sibling with the same words in every density, one element each, sizes (Compact smaller than Detailed for entries with counts; a row at least 64pt and no taller than the Compact card; rows of one section touch, gap 2pt or less). The "row no taller than Compact" and "gap 2pt or less" figures are my reading of "grouped rows in one card" and "rows at least 64pt", not spec numbers. Edge colour, avatar size and the tag icon replacing the initial are for the screenshots.
5. **Meta line**: "n of m bought, k by you, $S of $L" needs the per-list bought-by-you count (open data ask, S4 deviation). Tests do not require "by you"; they require the value to equal the Detailed value.
6. **Empty archived state**: no flow reaches it (the link exists only with archived lists) and the spec has no copy. Not tested; needs a spec line and a way to reach it.
7. **Archived row content**: spec 9 question 5 says it "reuses the Rows style" without saying what the meta line holds. Tests keep S4's contract (label "NAME. TITLE.", no value, no tag, no digits) and the grouped-card look.
8. **Scroll kept**: the test measures the SHOPPING FOR label before and after (2pt tolerance) after scrolling 120pt on `dashStress`. If Rows is so short that the page cannot stay at that offset, the content is clamped and the test would fail for a legitimate implementation; the fixture was not measured in Rows because the switch does not exist yet. Revisit if it fails green-side.
9. **accessibility5 SPENT**: "does not clip or wrap into a broken form" is read as "stays on one line". If the design lets it wrap at that size, say how a broken form is judged; the one-line check then needs a different bound. Also at accessibility5 a half-width cell could wrap its sub line "this year" while BOUGHT's "gifts" does not, which would show as unequal heights; one cell per row avoids that.
10. **Identifier names**: spec section 10 uses `dash.*`; the code and conventions use `dashboard.*`. I followed the code.

## Not done or partial

- The 8 unit tests were never executed (compile red only); the unit target does not build until the implementer adds the three members, which also blocks every UI plan run until then.
- Most density tests stop at the first `select(...)` today, so their detailed assertions (label/value equality, tag siblings, sizes, grouping, persistence, scroll anchor) are written but unproven until the switch exists. Expect some to need adjustment on first green run (notably the numeric thresholds in ambiguity 4 and 8).
- The two Layout tests at accessibility5 were not re-run after being reordered.
- Sign-out clearing of the view mode: not tested (ambiguity 1).
- Empty archived state: not tested (ambiguity 6).
- Screenshot pack: only the Detailed light variants ran; nothing was exported or viewed.
- The edge, avatar, bar and tag icon in Compact and Rows are not asserted anywhere (not observable).
- `Docs/process/ui-test-conventions.md` was not updated by the test-writer (outside its file list). Resolved: the S5 implementation commit updated it with the `archived.*` and `dashboard.viewSwitch*` identifiers, the Dashboard and Screenshots plans and the export command.
- Not run: verify.sh, Full, Smoke (they will be red or not build until S5; the unit target does not compile).
