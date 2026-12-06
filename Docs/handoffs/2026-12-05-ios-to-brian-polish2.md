# Handoff: iOS to Brian
Date: 2026-12-05
Package: POLISH2 (Record purchase sheet at accessibility sizes, screenshot pack gaps, two small visual fixes). Branch `feat/polish2-record-sheet-a11y`, four commits on `main` after `f7a8951` (PR 60). Not pushed; Brian pushes and opens the PR (`gh pr create --base main`).
Contract version: backend commit c3f19fbf5d9877bf110dc7542695e551ac306cb8, decisions revision 51, spec sha256 da7031872952 (read from `contract/` on disk)
Contract changed: no. Nothing under `contract/` or `LocalPackages/` was touched. No contract issues found (`Docs/contract-issues.md` unchanged).
What the receiving chat must do: see "Open questions for Brian"; the design chat reviews the frames listed below.
Issues resolved (client issue numbers): none (design review items R1, R2, R4, R5, R6 of `Docs/design/review-polish1-2026-12-05.md`; R3 not in this package).
Open questions for Brian: see below.
Track file: full replacement for PROGRAM-ios.md attached below
Append to history: below
PROGRAM.md change proposed: none

## What changed

| Commit | Story | Result |
|---|---|---|
| `134259e` POLISH2-1 | R2 | At accessibility Dynamic Type sizes the Record purchase and Cancel buttons are the last items in the sheet's scroll content; the Total cost field and its error scroll above the keyboard (scroll proxy and stable anchor, re-scroll on keyboard show). Pure `RecordSheetButtonPlacement` type, unit and scan tests, 3 UI tests. Normal sizes unchanged. The accessibility 5 UI tests were checked to fail on the old pinned layout (stash check) and the keyboard-up assertions did run (software keyboard shown) |
| `94d2d02` POLISH2-2 | R1, R6 | `typedCost` pack: "abc", "1000000" and a valid amount (3 frames per mode). Dashboard accessibility 5 packs: one scrolled `-lower` frame per density. Test code only; `ui-test-conventions.md` updated |
| `11dd636` POLISH2-3 | R4, R5 | Archive/Leave confirmation sheet fits its content at normal sizes (accessibility sizes unchanged). New token `openSegment` (light #E2E2E2 unchanged, dark #3D5750 from #2C3F3A, 1.27:1 to 1.81:1 against #1E2E2A) for the open progress segments and the legend "Open" swatch; `border` untouched |
| POLISH2-4 | reports and this note | Docs only |

Reports: `Docs/reports/POLISH2-1-record-sheet.md`, `POLISH2-2-pack.md`, `POLISH2-3-visual.md` (plus gate1, red-tests and implementation notes).

## Checks

- `scripts/verify.sh` was `=== verify: OK ===` after each story commit (POLISH2-3 run: `Test run with 6792 tests in 613 suites passed ... with 1 known issue.`).
- Targeted UI: `ListDetailPurchaseLargeTextUITests` 3 passed, `ListDetailPurchaseUITests` 9 passed, `ListDetailSheetsUITests` 11 passed, `DashboardDensityUITests` 3 passed.
- Limited Screenshots runs (`CT_SCREENSHOT_MATRIX=full`, one `--only` each): typedCost pack, the four Dashboard pack classes, `archiveConfirmation`, all passed. The whole Screenshots plan and the E2E lane were not run.
- **No zip was produced.** No repo script builds a zip; the runs leave xcresult bundles and I exported the attachments and `manifest.json` with `xcrun xcresulttool export attachments`: `/tmp/p2-typed-final` (typedCost, 12 frames), `/tmp/p2-d1-export` to `/tmp/p2-d4-export` (Dashboard, `-lower` frames), `/tmp/p23-att1` (archive), `/tmp/p23-att2` (dashNear). These are /tmp paths and will not last.

## Open questions for Brian

1. **Accessibility 5 typedCost frames.** At accessibility 5 the "abc" and "1000000" frames show the field and the whole error but the button label "Enter the total cost" sits under the number pad. The pad has no dismiss key and a drag or tap did not dismiss it in the test (four approaches). Options: accept, or add a launch flag or hook to show the sheet without the software keyboard for the pack. At normal sizes both frames show error and label.
2. **Archive sheet blank.** About 22% of the sheet is still blank below Cancel in the light frame (from about 45%); the rest is the bottom padding and the home-indicator safe area. Say if the safe-area inset should be accounted for.
3. **Spec 02 section 17 does not exist.** The prompt and the review cite it for the R2 decision; the file ends at section 15. The R2 text in the review and the prompt agree and were followed. The design chat should add the section.
4. **Dark open-segment contrast** is 1.81:1 (below 3:1). It is one step lighter as asked; the count text carries the meaning. Decide if a stronger track is wanted.
5. Not looked at by me: archive dark/accessibility 5 frames, the Leave sheet frame, dashNear compact and rows, dashOver, dashAllBought `-lower` frames, typedCost dark and accessibility 5 dark frames. Names were checked in the manifests only.
6. R3 (Children full-error tab bar shrinking to one circle) is not touched; it still needs the minimise-on-scroll check.
7. Untracked files left out of every commit: `Docs/design/review-polish1-2026-12-05.md` and `Docs/handoffs/2026-12-04-ios-to-brian-program-refresh.md` (not mine; commit them as you see fit).

## Not done or partial

The three items above (accessibility 5 label, Archive blank, spec section 17), the unlooked frames, and no durable screenshot zip. The budget-step buttons stay pinned at accessibility sizes (not in the brief). Reveal-scrolling in the Record sheet also runs at normal sizes (harmless; layout unchanged).

One line for section 9 of PROGRAM.md: POLISH2 (iOS): Record purchase sheet works at accessibility sizes, typedCost and Dashboard accessibility 5 pack gaps filled, Archive sheet fits, dark open segments lighter; branch `feat/polish2-record-sheet-a11y` ready for Brian to push, no contract change.

## 1. Full replacement for PROGRAM-ios.md

```markdown
# PROGRAM-ios: iOS track state

**Owner:** iOS chat. **Replaced:** at the end of every package (last item of the handoff note). **Last updated:** 2026-12-05, after the POLISH2 package (branch not yet pushed). Contract values were read from `contract/VERSION` on disk; unit test count is from the POLISH2-3 verify run.

Rules and shared state live in `PROGRAM.md`. Older entries live in `PROGRAM-history.md`.

## Now

| Item | State |
| --- | --- |
| Repo and branch | `mobile-ui`. Base branch is **`main`**. Branch `feat/polish2-record-sheet-a11y` (4 commits, POLISH2-1 to POLISH2-4) is ready for Brian to push and open a PR; not pushed. Uncommitted files left over from earlier work (`Package.resolved`, some `Docs/design` files and a handoff note) are kept out of every commit |
| Release | **On hold** (Brian, 2026-11-25) until the look and feel is right; date is not a constraint. No UI-touching feature packages run while the refresh is in flight |
| Last merge to `main` | PR #60 `f7a8951` (2026-12-05), POLISH1 (Dashboard and List detail polish) |
| Contract synced | backend `c3f19fbf5d9877bf110dc7542695e551ac306cb8`, decisions revision 51, spec `da7031872952`, `CONFORMANT`, synced 2026-12-01T18:54:08Z. Includes P27 (`quantityPurchasedByMe`). Behind `API_rewrite` `main` only by the family activity feed (`GET /users/me/activity`); additive. iOS does not sync the admin spec |
| Tests | Unit: 6792 passed (POLISH2-3 verify, 1 known issue). UI Full plan not re-run in POLISH2; last full result at save-password: 137 passed, 1 failed, 2 skipped (887 s). Known flaky: `testDSH10`, `testDSH14`, `Reachability_dashboard` under 3 workers (backlog B-7). Screenshots plan: light only by default, about 289 s; full matrix 1247 s (`CT_SCREENSHOT_MATRIX=full`) |

## Recent merges (newest first)

- #60 `f7a8951` POLISH1 (2026-12-05): "Lists" tab, bought-colour bars, full-error scroll and Retry, archive copy, cost parsing with inline errors, Record anyway variant, Dynamic Type caps, glyphs, chips.
- #59 `2693aac` UI test speed B (2026-12-04): big UI classes split, light-only screenshot packs, `-uiTestDashboardDensity`; Screenshots 289 s light.
- #58 `af94ad6` ui-test-save-password (2026-12-04): `-uiTestSignedIn`, Save Password sheet no longer breaks the tests.
- #57 `a26b7e9` LST1 list detail (2026-12-04): spec 02 rewrite, three item views, actions, Members and confirmation sheets, record-purchase quick sheet.

## Active work

**Design refresh**, by screen category. Dashboard category merged; List detail polished (POLISH1 merged, POLISH2 on a branch). Order agreed on 2026-12-04 (`Docs/design/polish-list-2026-12-04.md`):

1. Save Password fix: done (#58). Polish package POLISH1: merged (#60).
2. **POLISH2** (branch ready, not pushed): Record purchase sheet at accessibility sizes (R2), typedCost and Dashboard accessibility 5 pack frames (R1, R6), Archive sheet detent (R4), dark open-segment token (R5). Open: accessibility 5 typedCost label under the keyboard, Archive sheet still has padding blank, spec 02 section 17 missing on disk.
3. Brian pushes and merges POLISH2; run the Screenshots plan once and send the zip (a script-made zip does not exist; attachments are exported from the xcresult) to the design chat for review of R3 and the unlooked frames.
4. Call the List detail category complete.

After that: Item detail (spec 03 drafted in `Docs/design/ios-spec-03-item-detail.md`, open questions for Brian), then Forms, Profile, Entry and Help, Stats/Budgets/Purchases. Design language and per-screen specs are in `Docs/design/`; open decisions there are Nunito versus system font, the seasonal accent and the SF Symbols mapping.

**UI test infrastructure:** speed A, save-password and speed B are merged. Plan and tiers: `claude/ios-ui-testing-proposal.md`, repo `AGENTS.md`, `Docs/process/ui-test-timing.md`. Still open: B-7 flakes, B-8 E2E lane run.

## Parked

**UN1, the "Unavailable" display (P27).** Branch `feat/un1-unavailable`, 7 commits ahead of the old `main` (cut 2026-11-21, never pushed, no PR). Parked by Brian on 2026-12-04 until the design work is finished. Rule from the API chat: `quantityPurchasedByMe` absent means show the status as sent; PURCHASED and greater than 0 is "Purchased"; PURCHASED and 0 is "Unavailable"; PARTIAL stays Partial; the record-purchase button becomes a disabled "Not available for purchase" control only in the Unavailable case. Web has the same gap.

On revisit, do not merge the branch as is. Main has moved under it: LST1-1 already carries `quantityPurchasedByMe` on `ListItem` and the mapping, and main is synced to revision 51, so the branch's model change and its two contract sync commits are redundant. Write UN1 again as a smaller package on current `main` that adds the rule to LST1's item pill logic (`ListItemPill`) and to Item detail (spec 03), and take the rule type, tests, epic brief and handoff from the branch for reference. Fix the LST1-1 gap in the same package: the mock returns nil, not 0, for a caller who sees gift activity and has bought nothing. Add the UNAV scenario group to the validation plan then.

## Contract catch-up

Revision 51 is synced. Rows adopted or not needed are in `Docs/ios-catch-up.md`. Not adopted: the activity feed (`GET /users/me/activity`) and per-purchase `wrapped` (not surfaced; WRAPPED and GIFTED are reserved). Priority direction (1 is the highest) is undocumented in the contract; asked of the API team through the LST1 handoff.

## Real-mode checks not performed or not recorded (as of 2026-11-17, not re-checked)

TH1 (15 steps), TH1.1 (6), PAL1 (7), VER1 (8, quick smoke only), PH1 (10), IMG1 (17), CL1 (5), OL1 (12), LG1 (7); UX1a steps 14 and 15 and UX1b results. Nothing from LST1, POLISH1, POLISH2 or the UI-test packages has been checked in real mode. Real-device Face ID pass. Open problem AUTH-1E (60-second token refresh; LG1 check 4 is the diagnostic, result not reported).

## Release inputs (open for Brian)

- Apple Distribution certificate and ad hoc profile for `com.alberta.ChristmasTracker` with every family device. The 4.4 profile expired 2026-11-25; v2 install status on family devices is not recorded.
- Release script inputs (S3 upload key, bucket, manifest URL format, Apple team id, profile name); the iOS Sentry DSN in `Config-Secrets.xcconfig`.
- **App Store blocker:** the non-public `imageMetadata` key path in `LinkPresentationProductImageProvider.swift` (noted in `Docs/release-runbook.md`).

## Open items for the iOS chat

- Push-ready POLISH2 branch waits for Brian; design chat to add spec 02 section 17 and decide the accessibility 5 typedCost frames (accept, or a no-keyboard hook for the pack).
- R3 check: is the Children tab bar shrink the system minimise-on-scroll behaviour or set by the app.
- Small chore package for `master` leftovers: `scripts/verify.sh` compares against a local `master` that no longer exists, and some prompts still say `master` (grep output from Brian pending).
- Ask the API chat whether the `X-Session-Id` header (D13) is required for V1; iOS does not send it.
- `Docs/process/ui-test-conventions.md` still describes the Save Password flake and does not list `-uiTestSignedIn` (the POLISH2 edit added only the new frame names).
- If lists pull to refresh turns out to be a cancelled request (LG1 check 4), a small fix package that treats `URLError.cancelled` as cancellation.

## Banked work

Over-limit files to split after release (`ListService.swift` about 1169 lines, `AuthenticationService.swift` about 704, `ItemService.swift` about 414, `ChristmasTrackerApp.swift`); `SessionManager` and `LegacyTokenCleaning` still log error values; `AsyncImage` and `LPMetadataProvider` bypass the logging transport; LST1 backlog (`Docs/backlog.md`): B-1 server-side archived-list rule, B-2 "Purchases on this list", B-3 blind co-owner wording, B-6 dead types, B-9 session-end teardown with sheets open; Record sheet budget-step buttons stay pinned at accessibility sizes; the older polish list in `PROGRAM-history.md`. The brand red differs from web (iOS `#E8737E`, web `#E26F7A`); Brian picks one. PRD 14.5 (V8) amendment text: `test-plans/2026-11-15-prd-amendment-ios-version-enforcement.md`.

## Where to look

`CLAUDE.md`, `AGENTS.md`, `.claude/agents/`, `Docs/design/`, `Docs/backlog.md`, `Docs/handoffs/`, `Docs/reports/`, `Docs/process/`, `Docs/ios-catch-up.md`, `Docs/release-runbook.md`, `contract/VERSION`, `prompts/mobile-ui/`, `test-plans/`.
```

## 2. Append to history

```markdown
## 2026-12-05 (iOS, rolled off PROGRAM-ios.md)

- #56 `cf396b6` UI test speed A (2026-12-02): `ui-test.sh` `--only`, timing, default 3 workers, `AGENTS.md` test tiers.
- #55 DSH1 review fixes. #54 ERR1 full error state. #53 DSH1b dashboard follow-ups. #52 DSH1 dashboard (2026-11-30).
- Active-work steps done: Save Password fix (#58); polish package POLISH1 (#60).
- Open items closed: "review the polish package report when Brian pastes it" (POLISH1 reviewed by the design chat, review file `Docs/design/review-polish1-2026-12-05.md`).
```
