# Handoff: iOS to Brian
Date: 2026-12-05 (the prompt suggested 2026-12-06; the system date was still 2026-12-05 when I finished)
Package: POLISH3 (Dashboard card chips, cost field and submit label at accessibility sizes, dark open segments). Branch `feat/polish3-a11y-chips-cost`, four commits on `main` after `eef3b5f` (PR 61). Not pushed; Brian pushes and opens the PR (`gh pr create --base main`).
Contract version: backend commit c3f19fbf5d9877bf110dc7542695e551ac306cb8, decisions revision 51, spec sha256 da7031872952 (read from `contract/` on disk; STATUS CONFORMANT)
Contract changed: no. Nothing under `contract/` or `LocalPackages/` was touched. No contract issues found.
What the receiving chat must do: the design chat reviews the frames listed below and decides the two open points (open-segment loudness, how mild the dimmed button is).
Issues resolved (client issue numbers): none (design review items R7, R8, R5, R9 of the POLISH2 screenshot review, `Docs/design/ios-spec-02-list-detail.md` section 17 items 4 to 7).
Open questions for Brian: see below.
Track file: full replacement for PROGRAM-ios.md attached below
Append to history: below
PROGRAM.md change proposed: none

## What changed

| Commit | Story | Result |
|---|---|---|
| `a42ff6c` POLISH3-1 | R7 | At accessibility sizes the Detailed Dashboard card stacks its chip below the name and list title; name and title take the full width beside the avatar. Applies to every chip (Over by, Near limit, Co-owner, Viewer, Not shared yet, Shared with N). Pure `DashboardCardChipPlacement`, unit, scan and 4 UI tests. Normal sizes, Compact and Rows unchanged |
| `7da6bf7` POLISH3-2 | R8 | At accessibility sizes the Record purchase cost row stacks: "Total cost" label above a full-width field, "$" at the start of the field line; "1000000" and "999999.99" read back in full. Pure `RecordSheetCostRowPlacement`, unit, scan and 3 UI tests; POLISH2-1 tests pass unedited. Normal sizes unchanged |
| `bb82e94` POLISH3-3 | R5, R9 | Dark `openSegment` `#3D5750` to `#567B71`: 1.81:1 to 3.02:1 on the card (`#1E2E2A`), 2.27:1 to 3.78:1 on the page (`#0F1A17`). Dimmed primary button: only the fill dims (opacity 0.75 light, 0.85 dark), the label keeps 4.68:1 to 4.90:1 (was 2.47 to 2.62). One use of `dimmed: true` (Record purchase), shared style fixed |
| POLISH3-4 | reports and this note | Docs only |

Reports: `Docs/reports/POLISH3-1-card-chips.md`, `POLISH3-2-cost-field.md`, `POLISH3-3-tokens.md`.

## Checks

- `scripts/verify.sh`: `=== verify: OK ===` after each story commit (POLISH3-1 run 267 s; POLISH3-2 run 227 s; POLISH3-3 run `Test run with 6808 tests in 618 suites passed ... with 1 known issue.`, 273 s). One run during POLISH3-2 (piped through `tail`) printed `=== verify: FAILED ===` with the stage not captured; reruns with no change passed (cause unknown, treated as flaky).
- Targeted UI: `DashboardAccessibilityUITests` and `DashboardDensityUITests` 11 passed together; `ListDetailPurchaseLargeTextUITests` 6 passed; `ListDetailPurchaseUITests` 9 passed.
- Limited Screenshots runs (`CT_SCREENSHOT_MATRIX=full`, one `--only` each, workers 1): `DashboardNearScreenshotPackUITests`, `DashboardOverScreenshotPackUITests`, `ListDetailPurchaseScreenshotPackUITests/testScreenshotPack_typedCost`, all `--- overall: pass ---`. The whole Screenshots plan and the E2E lane were not run.
- **Zip:** `build/polish3-shots.zip` (`build/` is git-ignored, confirmed). Inside, one folder per run with the PNGs and `manifest.json`: `dashboard-near/` (12 frames), `dashboard-over/` (13), `typedcost/` (12). Manifest names for the frames that show the changes: `dashNear-accessibility5-detailed`, `dashNear-accessibility5-detailed-lower`, `dashNear-dark-detailed`; `dashOver-accessibility5-detailed`, `dashOver-accessibility5-detailed-lower`, `dashOver-dark-detailed`; `listDetailPurchase-typedCost-accessibility5-01` to `-03` and `-accessibility5-dark-01` to `-03`. The Dashboard packs only make accessibility 5 frames in light, so there is **no accessibility 5 dark Dashboard frame**; typedCost does have accessibility 5 dark.

## Open questions for Brian

1. **Open-segment loudness.** `#567B71` is the smallest step that reaches 3:1 on the card, and it sits 1.95:1 from the filled green (was 3.25:1). It reads clearly in the Near dark frame but is closer to the bought colour than before. Accept, or give up 3:1 for a quieter value.
2. **Dimmed submit button is mild.** To keep 4.5:1 with a full-strength label, the fill can only fade to 0.75 (light) and 0.85 (dark) opacity, so "dimmed" is a small difference from the active button; the words "Enter the total cost" carry the state. Accept, or change the label colour/fill pair.
3. **Accessibility 5 typedCost frames** still show the button label under the number pad (POLISH2 open question 1 is unchanged).
4. **Chip accessibility.** The chip was already, and still is, its own VoiceOver element beside the card element (spec 5.1 reading); the prompt wording says "part of the card's one element". No VoiceOver pass was done.
5. Not looked at by me: all `dashOver` frames, the Compact and Rows accessibility 5 frames, typedCost dark and accessibility 5 dark frames, and any frame showing the dimmed button.
6. Untracked files left out of every commit: none this time besides `build/` (ignored). `Package.resolved` was not modified.

## Not done or partial

- Name and title frames are not queryable (the card is one accessibility element), so "name at least half the card width" is checked by eye on one screenshot only; the UI test asserts chip position instead. "Field minY within the label row" became "label `midY` within the field's vertical extent", and its same-line assertion can pass vacuously (see the POLISH3-2 report).
- The "$" position in the stacked cost row has no frame assertion.
- R9 and R5 ratios are calculated from tokens, not measured on pixels.
- The Story 2 implementer's first `verify.sh` failure was not diagnosed.
- During the run, one sub-agent's replies to a follow-up were not delivered (it kept background work open); I checked the file state and reran the UI class and `verify.sh` myself.

One line for section 9 of PROGRAM.md: POLISH3 (iOS): Dashboard card chips stack under the name at accessibility sizes, Record purchase cost field is full width at accessibility sizes, dark open segments at 3:1 and dimmed submit label at 4.5:1; branch `feat/polish3-a11y-chips-cost` ready for Brian to push, no contract change.

## 1. Full replacement for PROGRAM-ios.md

```markdown
# PROGRAM-ios: iOS track state

**Owner:** iOS chat. **Replaced:** at the end of every package (last item of the handoff note). **Last updated:** 2026-12-05, after the POLISH3 package (branch not yet pushed). Contract values were read from `contract/VERSION` on disk; unit test count is from the POLISH3-3 verify run.

Rules and shared state live in `PROGRAM.md`. Older entries live in `PROGRAM-history.md`.

## Now

| Item | State |
| --- | --- |
| Repo and branch | `mobile-ui`. Base branch is **`main`**. Branch `feat/polish3-a11y-chips-cost` (4 commits, POLISH3-1 to POLISH3-4, on top of `eef3b5f`) is ready for Brian to push and open a PR; not pushed. `Package.resolved` and some `Docs/design` files may be uncommitted; they are kept out of every commit |
| Release | **On hold** (Brian, 2026-11-25) until the look and feel is right; date is not a constraint. No UI-touching feature packages run while the refresh is in flight |
| Last merge to `main` | PR #61 `eef3b5f` (2026-12-05), POLISH2 |
| Contract synced | backend `c3f19fbf5d9877bf110dc7542695e551ac306cb8`, decisions revision 51, spec `da7031872952`, `CONFORMANT`, synced 2026-12-01T18:54:08Z. Includes P27 (`quantityPurchasedByMe`). Behind `API_rewrite` `main` only by the family activity feed (`GET /users/me/activity`); additive. iOS does not sync the admin spec |
| Tests | Unit: 6808 passed (POLISH3-3 verify, 1 known issue). UI Full plan not re-run in POLISH2 or POLISH3; last full result at save-password: 137 passed, 1 failed, 2 skipped (887 s). Known flaky: `testDSH10`, `testDSH14`, `Reachability_dashboard` under 3 workers (backlog B-7); one undiagnosed `verify.sh` failure during POLISH3-2 passed on rerun. Screenshots plan: light only by default, about 289 s; full matrix 1247 s (`CT_SCREENSHOT_MATRIX=full`) |

## Recent merges (newest first)

- #61 `eef3b5f` POLISH2 (2026-12-05): Record purchase buttons in scroll at accessibility sizes, typedCost and Dashboard accessibility 5 pack frames, Archive sheet detent, `openSegment` token.
- #60 `f7a8951` POLISH1 (2026-12-05): "Lists" tab, bought-colour bars, full-error scroll and Retry, archive copy, cost parsing with inline errors, Record anyway variant, Dynamic Type caps, glyphs, chips.
- #59 `2693aac` UI test speed B (2026-12-04): big UI classes split, light-only screenshot packs, `-uiTestDashboardDensity`; Screenshots 289 s light.
- #58 `af94ad6` ui-test-save-password (2026-12-04): `-uiTestSignedIn`, Save Password sheet no longer breaks the tests.

## Active work

**Design refresh**, by screen category. Dashboard category merged; List detail polished (POLISH1 and POLISH2 merged, POLISH3 on a branch). Order agreed on 2026-12-04 (`Docs/design/polish-list-2026-12-04.md`):

1. Save Password fix (#58), POLISH1 (#60), POLISH2 (#61): done.
2. **POLISH3** (branch ready, not pushed): Dashboard card chip stacks below name and title at accessibility sizes (R7), Record purchase cost row stacks (R8), dark `openSegment` `#567B71` (R5), dimmed submit label 4.5:1 by dimming only the fill (R9). Open: open-segment loudness, how mild the dimmed button is, typedCost accessibility 5 label under the keyboard.
3. Brian pushes and merges POLISH3; send `build/polish3-shots.zip` (made from xcresult exports; no repo script builds a zip) to the design chat; run the full Screenshots plan once after that if the design chat wants the whole set.
4. Design chat reviews the frames, including R3 (Children full-error tab bar: system minimise-on-scroll, no change), and calls the List detail category complete.

After that: Item detail (spec 03 drafted in `Docs/design/ios-spec-03-item-detail.md`, open questions for Brian), then Forms, Profile, Entry and Help, Stats/Budgets/Purchases. Design language and per-screen specs are in `Docs/design/`; open decisions there are Nunito versus system font, the seasonal accent and the SF Symbols mapping.

**UI test infrastructure:** speed A, save-password and speed B are merged. Plan and tiers: `claude/ios-ui-testing-proposal.md`, repo `AGENTS.md`, `Docs/process/ui-test-timing.md`. Still open: B-7 flakes, B-8 E2E lane run.

## Parked

**UN1, the "Unavailable" display (P27).** Branch `feat/un1-unavailable`, 7 commits ahead of the old `main` (cut 2026-11-21, never pushed, no PR). Parked by Brian on 2026-12-04 until the design work is finished. Rule from the API chat: `quantityPurchasedByMe` absent means show the status as sent; PURCHASED and greater than 0 is "Purchased"; PURCHASED and 0 is "Unavailable"; PARTIAL stays Partial; the record-purchase button becomes a disabled "Not available for purchase" control only in the Unavailable case. Web has the same gap.

On revisit, do not merge the branch as is. Main has moved under it: LST1-1 already carries `quantityPurchasedByMe` on `ListItem` and the mapping, and main is synced to revision 51, so the branch's model change and its two contract sync commits are redundant. Write UN1 again as a smaller package on current `main` that adds the rule to LST1's item pill logic (`ListItemPill`) and to Item detail (spec 03), and take the rule type, tests, epic brief and handoff from the branch for reference. Fix the LST1-1 gap in the same package: the mock returns nil, not 0, for a caller who sees gift activity and has bought nothing. Add the UNAV scenario group to the validation plan then.

## Contract catch-up

Revision 51 is synced. Rows adopted or not needed are in `Docs/ios-catch-up.md`. Not adopted: the activity feed (`GET /users/me/activity`) and per-purchase `wrapped` (not surfaced; WRAPPED and GIFTED are reserved). Priority direction (1 is the highest) is undocumented in the contract; asked of the API team through the LST1 handoff.

## Real-mode checks not performed or not recorded (as of 2026-11-17, not re-checked)

TH1 (15 steps), TH1.1 (6), PAL1 (7), VER1 (8, quick smoke only), PH1 (10), IMG1 (17), CL1 (5), OL1 (12), LG1 (7); UX1a steps 14 and 15 and UX1b results. Nothing from LST1, POLISH1 to POLISH3 or the UI-test packages has been checked in real mode. Real-device Face ID pass. Open problem AUTH-1E (60-second token refresh; LG1 check 4 is the diagnostic, result not reported).

## Release inputs (open for Brian)

- Apple Distribution certificate and ad hoc profile for `com.alberta.ChristmasTracker` with every family device. The 4.4 profile expired 2026-11-25; v2 install status on family devices is not recorded.
- Release script inputs (S3 upload key, bucket, manifest URL format, Apple team id, profile name); the iOS Sentry DSN in `Config-Secrets.xcconfig`.
- **App Store blocker:** the non-public `imageMetadata` key path in `LinkPresentationProductImageProvider.swift` (noted in `Docs/release-runbook.md`).

## Open items for the iOS chat

- Push-ready POLISH3 branch waits for Brian; design chat to decide the open-segment loudness, the dimmed-button strength, and the typedCost accessibility 5 frames (accept, or a no-keyboard hook for the pack).
- Small chore package for `master` leftovers: `scripts/verify.sh` compares against a local `master` that no longer exists, and some prompts still say `master` (grep output from Brian pending).
- Ask the API chat whether the `X-Session-Id` header (D13) is required for V1; iOS does not send it.
- `Docs/process/ui-test-conventions.md` still describes the Save Password flake and does not list `-uiTestSignedIn`.
- If lists pull to refresh turns out to be a cancelled request (LG1 check 4), a small fix package that treats `URLError.cancelled` as cancellation.

## Banked work

Over-limit files to split after release (`ListService.swift` about 1169 lines, `AuthenticationService.swift` about 704, `ItemService.swift` about 414, `ChristmasTrackerApp.swift`); `SessionManager` and `LegacyTokenCleaning` still log error values; `AsyncImage` and `LPMetadataProvider` bypass the logging transport; LST1 backlog (`Docs/backlog.md`): B-1 server-side archived-list rule, B-2 "Purchases on this list", B-3 blind co-owner wording, B-6 dead types, B-9 session-end teardown with sheets open; Record sheet budget-step buttons stay pinned at accessibility sizes; Dashboard card name and title are not queryable in UI tests (one accessibility element); the older polish list in `PROGRAM-history.md`. The brand red differs from web (iOS `#E8737E`, web `#E26F7A`); Brian picks one. PRD 14.5 (V8) amendment text: `test-plans/2026-11-15-prd-amendment-ios-version-enforcement.md`.

## Where to look

`CLAUDE.md`, `AGENTS.md`, `.claude/agents/`, `Docs/design/`, `Docs/backlog.md`, `Docs/handoffs/`, `Docs/reports/`, `Docs/process/`, `Docs/ios-catch-up.md`, `Docs/release-runbook.md`, `contract/VERSION`, `prompts/mobile-ui/`, `test-plans/`.
```

## 2. Append to history

```markdown
## 2026-12-05 (iOS, rolled off PROGRAM-ios.md, POLISH3)

- #57 `a26b7e9` LST1 list detail (2026-12-04): spec 02 rewrite, three item views, actions, Members and confirmation sheets, record-purchase quick sheet.
- Active-work steps done: POLISH2 (#61).
- Open items closed: "push-ready POLISH2 branch waits for Brian" (merged as #61); "R3 check" resolved by the design chat (system minimise-on-scroll, no change, spec 02 section 17 item 8).
```
