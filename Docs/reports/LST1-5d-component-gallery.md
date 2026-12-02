# LST1-5d: component gallery and screenshot pack (visual check of 5a to 5c)

Branch `feat/lst1-list-detail`. Test-support story added after 5c because the 5a to 5c components are on no screen yet: a UI-test-only gallery plus a screenshot pack so they could be looked at. One real component defect was found by the images and fixed here. Contract CONFORMANT, revision 51. No API models or networking.

## What changed

- `App/UITestSupport/ListDetailComponentGallery.swift`: one scrollable screen with the real components and fixture data: strong stat cells (including warn and OVER BY), every tag, a header sentence for every tone, `HeaderBackground`, every pill case, Surprise combined with partial, bought by you and already bought, priority labels in two hues, group headers (switch as accessory, a note, flat), the list switch and the Dashboard switch, `ListDetailSkeleton`, a gallery grid via `GalleryLayout.columns`, and a toast (shown only while the last section is on screen). Rows use a private `FitRow` (one row when it fits, a column otherwise and always at accessibility sizes).
- Launch flag `-uiTestComponentGallery` in `UITestLaunchOptions.swift` (`parse` returns `.none` in production, so a release build ignores it) and one `else if` branch in `ChristmasTrackerApp.body` placed after the configuration-error branch (a first placement broke `BootstrapSourceScanTests/bodyShowsConfigurationErrorInsteadOfContent`).
- `ChristmasTrackerUITests/ListDetailComponentsScreenshotPackUITests.swift`: captures the gallery in light, dark, and accessibility5 light and dark, scrolling to `gallery.end` (cap 24 swipes), plus one extra `-toast` shot. Added to `Screenshots.xctestplan` and skipped in `Full.xctestplan`; `Docs/process/ui-test-conventions.md` describes it. Identifiers: `gallery.root`, `gallery.end`, `gallery.section.<title>`.
- Component fix found by the images: `HeaderSentenceView` broke long words mid-word at accessibility5 ("Everythin / g's bought") because the icon column left the headline about 60% of the width. New pure rule `HeaderSentenceLayout.stacksIcon(dynamicTypeSize:)` (accessibility sizes): the icon now stacks above the words there; below accessibility sizes the layout is unchanged. New `HeaderSentenceLayoutTests.swift` pins the rule and scans the view source. This is the view shared with the Dashboard, so the Dashboard header also stacks its icon at accessibility sizes (intended; its identifier `dashboard.sentence` and its single VoiceOver element are unchanged).

## Commands and raw output

Screenshots plan (final, implementer): `run 1: pass, 10 passed, 0 failed, 0 skipped, 1052s, exit 0, bundle /tmp/ct-ui-results-Screenshots-1796234658-1.xcresult` (4 dashboard pack tests, 2 full-error pack tests, 4 gallery tests).

`scripts/test.sh` (implementer): `--- tests: 6304 passed, 0 failed, 0 skipped ---`. `scripts/verify.sh` (implementer): `=== verify: OK ===`.

`scripts/ui-test.sh Dashboard`: first run after the sentence fix `58 passed, 1 failed, 1 skipped` (`DashboardStateUITests/testDSH11_loading_skeletonThenContent`, "dashboard.loading (the skeleton) did not appear"); rerun by the orchestrator, same tree: `run 1: pass, 59 passed, 0 failed, 1 skipped, 999s, exit 0` (`ArchivedListsUITests` and `DashboardHeaderUITests` also passed). The earlier 5c-era failures of `ArchivedListsUITests` (event-synthesis timeouts) did not recur either. These look like flakes; I did not run them on `main`.

Images (all in `/tmp`, outside the repo): round 1 `/tmp/lst1-5d-named-20261202-1` (32 images); final round `/tmp/lst1-5d-named-20261202-4`: `listDetailGallery-light-01..06` and `-07-toast`, `-dark-01..06` and `-07-toast`, `-accessibility5-01..17` and `-18-toast`, `-accessibility5-dark-01..17` and `-18-toast` (plus the 43 older Dashboard and full-error images).

## Visual findings (acceptance-reviewer on round 1, orchestrator spot checks on later rounds)

- Normal size, light and dark: nothing contradicts the spec or design language. Strong stat cells read stronger than the Dashboard's; all tags carry an icon or word; all six pill cases render (Surprise dashed with sparkle and word, Gifted gold with dark text in both modes); priority bars readable with the word; group headers, view switch selected state, two-column gallery grid and the toast legible; the Dashboard header and switch look unchanged (by eye, no pixel diff).
- Round 1 accessibility5: all 22 images overflowed horizontally. Cause was the harness (non-wrapping rows), fixed here by adaptive rows; the images were recaptured.
- Final accessibility5 rounds: per the implementer, which opened all light and dark accessibility5 shots, no shot has horizontal overflow, overlap, mid-word break in a component or unreadable element; I opened accessibility5 `-04` (light) and `-dark-12` and confirm "Everything's bought" on one line with the icon above and the group headers uncut.
- Fixed from the review: the BY YOU fixture used the wrong colour (now BOUGHT, per spec 4.4); Surprise-plus-state combinations added; the toast no longer covers other shots.

## Design-chat questions (judgement calls, nothing contradicts the spec)

1. Wrapped (cocoa tint) is nearly the same pale warm grey as Already bought in light mode; only the gift icon and word tell them apart.
2. A no-tone sentence uses the same calm check icon as "Everything's bought", so "3 items still to buy" shows a "done" check. This matches the Dashboard's none tone.
3. The Dashboard switch uses the card-text glyph for "Compact"; the list switch uses it for "Detailed".
4. The list skeleton has no stat-cell row (design language 8: "skeleton blocks in the shape of the real content"); shimmer phase differs per block (static frames only).
5. Neutral, Archived and All bought chips are pale against their backgrounds in light mode (word and icon carry them).
6. At accessibility5 a group header wraps at its separator ("BOUGHT" then "· 12") rather than mid-word; the count lands on its own line.
7. The group icon tile radius 8 versus "icon tiles 13" (from 5b).

## Deviations

- Exports are in `/tmp`, not `$CLAUDE_JOB_DIR/tmp`: a hook blocks shell commands touching `.claude/`. A small rename script ran from `/tmp/lst1-5d-scripts/` (outside the repo, `python3 -I`).
- The gallery fixtures are the implementer's picks, not from the spec: "Surprise partial + surprise" is `.partial(2 of 3)` plus `.surprise` (no such case in `ListItemPill`); priority hues c1 and c4.
- The `swiftui-expert-skill` was not invoked in 5a, 5b, 5c or 5d (not available to the implementers): process deviation against CLAUDE.md.
- The smoke flake check (`scripts/ui-test.sh Smoke --repeat 5`) was not run.

## Not done or partial

- Only the implementer and the acceptance-reviewer (round 1) and I (spot checks) looked at the images; there was no second acceptance-reviewer pass on the final rounds, and the default-size light and dark shots of the later rounds were not re-opened.
- Not verifiable from stills: the pressed state of the switch, Reduce Motion behaviour (static skeleton, fade toast), VoiceOver wording of the "Item view" group, the toast position relative to a real tab bar (the gallery has no tab bar).
- The adaptive stat-cell reflow ("cells wrap to two rows at larger Dynamic Type") is not a property of `StatCell` (it uses `fixedSize(horizontal: true)`); the gallery arranges it with `FitRow`. The real adaptive layout belongs to the LST1-6 screen, mirroring the Dashboard header's column layout.
- Flakes (DSH11, two Archived tests, three E2E tests) were not baselined on `main`.
