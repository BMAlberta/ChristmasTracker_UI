# LST1-6b: list detail header, item rows, gallery cards, groups, empty card, body

Branch `feat/lst1-list-detail`. Implementer built the pure layout types and the views, added a scenario host and screenshot pack; convention-reviewer (no mechanical blocks, two accessibility defects, fixed) and acceptance-reviewer on the images (approve with notes, no privacy defect) both ran. Plan: `Docs/reports/LST1-6-gate1.md` (6b). Contract CONFORMANT, revision 51. No API models or networking. Views take closures only: no behaviour is wired (6c).

## What changed

- Views (`Features/Lists/Components`): `ListDetailHeaderView` (back, menu, plus 44pt circles with the right visibility; avatar tile; title; meta and theme lines; divider; chip; `HeaderSentenceView`; adaptive stat cells), `ListDetailItemRowView` (Detailed and Compact), `ListDetailGalleryCardView`, `ListDetailGroupsView`, `ListDetailEmptyCardView`, `ListDetailBody` (scroll root `listDetail.root`, banner slot), `EqualWidthRow`, and shared `ListItemThumbnail`, `ListItemBuyButton`, `ListItemRowParts`.
- Pure types (`Features/Lists/ViewState`): `ListDetailHeaderLayout.swift` (stat-cell layout candidates and pick rule, avatar stacking, `ListDetailHeaderButtons`, stat cell mapping) and `ListDetailRowLayout.swift` (row trailing, Buy label, pill placement, `stacksBuy`, group layout, `barStyle(isOwnList:hue:)`).
- Tokens: `AppSize.itemThumbnail`, `galleryImageHeight`, `groupHeaderGap`, `priorityLabelGap`; helper `AccessibilityID.make(_:id:suffix:)`.
- Test host: `-uiTestListDetailBody <scenario>` (17 scenarios) renders the real body from fixtures; ignored in production builds; branch placed after the configuration-error branch (pinned by a scan). Screenshot pack `ListDetailBodyScreenshotPackUITests` (in `Screenshots.xctestplan`, skipped in `Full`), and runtime pins `ListDetailBodyUITests` (in `Full`).
- Review rulings (spec 10 wins over spec 13): the chip Tag is drawn above the sentence but hidden from VoiceOver and its words are spoken inside the single `list.sentence` element (`HeaderSentenceView.spokenChipText`, default nil, so the Dashboard is unchanged); the pill is drawn but hidden from VoiceOver and the row label carries the state words. `list.chip` and `list.item.<id>.pill` are therefore not queryable; noted in the repo spec (`Docs/design/ios-spec-02-list-detail.md` sections 4.3 and 13). The spec section 4.3 also gained the blind co-owner rule 0.
- Fixes after review: stress fixture's partial pill made valid; token gaps between group tile and label and between priority glyph and word; own-list priority bars use the brand green (avatar is brand green); `High` is unbreakable (found in images); stat cells try equal widths, then natural widths three across, then two then one, then a column.

## Commands and raw output

Red (first pass): first compile error from `xcrun xcresulttool get build-results`: `Cannot find type 'ListDetailBodyScenario' in scope` (`ListDetailBodyScenarioTests.swift:62`). Caveat: the two pure ViewState files were written before red was captured, so only the scenario type was missing.

Final (implementer): `scripts/test.sh`: `--- tests: 6472 passed, 0 failed, 0 skipped ---`. `scripts/verify.sh`: build 10s, unit tests 101s, ui smoke 27s, total 176s, `=== verify: OK ===`.

UI plans: `scripts/ui-test.sh Screenshots`, final packs: `run 1: pass, 27 passed, 0 failed, 0 skipped, 2134s` (full pack, before the Gate 2 fixes), `4 passed` (recipient, stress, overBudget, emptyRecipient after the `High` fix) and `3 passed` (overBudget, nearLimit, shopper after the stat-cell order fix). `scripts/ui-test.sh Full` (implementer, before the stat-cell order fix): `run 1: fail, 67 passed, 1 failed, 2 skipped, 1091s`; the one failure is `DashboardStateUITests/testDSH11_loading_skeletonThenContent` ("No matches found for dashboard.loading"), a flake that also failed once in the 5d run and passed on rerun; the 2 skipped are E2E tests that skip without an E2E instance. All 5 `ListDetailBodyUITests` passed. Full UI run by the orchestrator after the last change (stat-cell order fix): `run 1: fail, 67 passed, 1 failed, 2 skipped, 1094s, exit 65`, the same single failure `DashboardStateUITests/testDSH11_loading_skeletonThenContent`. It has now failed in three Full or Dashboard runs on this branch (5d, 6b implementer, 6b orchestrator) and passed in two Dashboard-only reruns. Reading the test: the `dashSlowLoad` fixture holds the request for a fixed window after sign-in and the test only looks for `dashboard.loading` after the login steps, so a slow simulator can let the hold end first (a timing race by design). Nothing in LST1 touches the Dashboard loading path, but I did not baseline it on `main`; logged as `Docs/backlog.md` B-4.

Images (in `/tmp`, outside the repo): full pack after the Gate 2 fixes `/tmp/lst1-6b-named-4/` (338 `listDetailBody-` files, list in `/tmp/lst1-6b-scripts/names4.txt`), `-5` (four scenarios after the `High` fix), `-6` (overBudget, nearLimit, shopper after the stat-cell order fix).

## Visual findings

- Acceptance-reviewer (images of round 3): privacy PASS for recipient, viewer and blind co-owner in all four modes: a single flat group, no pill, cell, count, spend, who-bought, surprise group, Buy button, state word or empty slot; the item-view switch and empty states hint at nothing. Sighted views: three groups in order, every pill style per 5.3, Buy buttons only on open or partial items, header buttons correct per scenario, chips, tones and cells correct, archived has no plus and no limit state. Compact and Gallery densities render as spec 5.1 and 5.2.
- Orchestrator opened `listDetailBody-overBudget-light-01` in `-4` (stat cells wrapped to two rows at the default size, a regression of the equal-width fix) and in `-6` (three in one row again, all text drawn).

## Design-chat questions (judgement calls, no spec contradiction)

1. At accessibility5 the circle buttons scale to about 125pt, wrap to two rows and make the header about two screens tall; the Buy button scales the same way (rows about 440 px tall).
2. The avatar tile is vertically centred against a three-line title instead of top-aligned.
3. Gallery cards end at different heights in a row and the meta line layout differs between cards.
4. A bare "·" can start a wrapped meta line at accessibility5; at accessibility5 "$2,499.99 ·" can dangle with "Qty 12" on the next line.
5. The archived list keeps a STILL TO BUY group header (spec 7 does not forbid it); an archived own list reads "Nothing here yet" which is slightly odd.
6. A single word wider than the screen still breaks at accessibility5 (for example "Antidisestablishmentarianism:" in the stress fixture).
7. The blind co-owner sentence ("Add items to NAME's list" / "Manage this list.") is now in the spec table (decision of 2026-12-01); product to revisit (backlog B-3).
8. Wrapped (cocoa) versus Already bought pale-grey likeness and the Detailed glyph shared with the Dashboard's Compact (from 5d).

## Deviations

- Spec 10 versus 13 rulings above (two identifiers dropped).
- Stat cell labels are the content model's labels applied outside `StatCell`; the runtime pin shows `list.stat.spent` reads "Spent, $250.50 of $600.00".
- `ListDetailBody` takes `recipientName` and `hue` as parameters (the 6a content model carries neither); 6c supplies them.
- Thumbnails and gallery image tiles are neutral (not hue tinted), rows drop the thumbnail at accessibility sizes, and the nav row falls back to two rows then one per button at large sizes.
- The scenario host gate depends on `AppConfiguration.appEnvironment != "production"` (same pattern as the gallery and `-mockFixture`); a staging or TestFlight build could reach it with launch arguments. No `#if DEBUG` wrapper was added.
- Process misses by the implementer: one Python heredoc and some `sed -i` (against the command habits); `swiftui-expert-skill` not available to it (as in 5a to 5d); Smoke `--repeat 5` flake check not run; `Screenshots.xctestplan` was trimmed temporarily for partial reruns and restored (the diff shows only the added class).
- No existing test was edited; the implementer's own new scan tests were updated for the rulings (`headerAccessibility`, `headerIdentifiers`, `rowIdentifiers`, `rowAccessibility`, `headerStatLayout`).

## Not done or partial

- Not wired: taps, Buy, plus, menu, back, the stale banner (slot never rendered by any scenario), the item-view store injection and scroll position kept; the stats-loading caller carrying `@Instrumented` is 6c.
- Images not opened by anyone: most of the accessibility5 and dark shots of the sighted scenarios (coOwner, member, nearLimit, allBought, empty ones, shopperCompact and shopperGallery in dark and accessibility5); the middle stat-cell layout (two then one) was never seen on screen and the order rule is tested only with widths measured from earlier screenshots.
- Not verifiable from stills: VoiceOver reading order (the runtime pins check label text, not speech), pressed states, Reduce Motion, tap behaviour, the real tab bar, the Dashboard header pixel-by-pixel (it gained the optional `spokenChipText`; unit and UI tests pass).
- The blind view rendering is pinned at model and layout level and by runtime tests on the scenarios; there is no test against a real server.
- `testDSH11` flake not baselined on `main`.
