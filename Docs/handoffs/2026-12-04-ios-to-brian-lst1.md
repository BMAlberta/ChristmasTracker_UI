# iOS handoff to Brian, 2026-12-04 (LST1 package: List detail, spec 02)

Source: `Docs/design/ios-spec-02-list-detail.md`. Branch `feat/lst1-list-detail`, from main after the DSH1 and ERR1 work, with main (UI test speed A) merged in. One commit per story, nothing pushed. Stories: LST1-0 audit and Gate 1, 1 data layer, 2 flag logic, 3 item logic, 4 sentence and cells, 5a to 5d components and a gallery for a visual check, 6a to 6c content model, views and wiring, 7 sheets, 8 record purchase, 9 fixtures and UI matrix, 10 priority copy. Per-story reports are `Docs/reports/LST1-*.md`; the audit and decisions are `Docs/reports/LST1-0-data-feasibility.md` and `Docs/reports/LST1-gate1.md`.

## Contract issues found

None filed against the server. Three notes for `Docs/contract-issues.md` or the API team (nothing was added to that file):

1. The iOS `contract/` was 10 revisions behind the backend (revision 41 against 51) when the package started, which hid the per-item "bought by you" count (`Item.quantityPurchasedByMe`, P27). You re-synced it; the derived client spec was regenerated with `scripts/make-client-spec.sh` and `getHealth` (public, never called by the app) was added to `publicOperationIDs`.
2. Priority direction is undocumented in the contract: the server sorts ascending (1 is the highest) and the web uses 1 to 3 High, 4 to 6 Medium, 7 to 10 Low. The iOS Add and Edit item forms said the opposite (fixed in LST1-10).
3. Archived lists: client-guide 6.6 (L16) says clients add no archived-specific rule, and the server flags still allow adding items and recording purchases on an archived list; spec 02 says otherwise. See "Decisions" (D5 and backlog B-1).

## What changed

- Data: `ListItem.quantityPurchasedByMe` carried from the generated client to the domain model and mock (nil for blind callers, never invented).
- Pure logic (`Features/Lists/ViewState`): view kind (sighted, recipient, blind contributor, viewer) from capability flags only, plus and menu rows, Buy visibility, members sheet rules, item grouping and sort, pills, the priority map, counts, the ten-rule header sentence, stat cells, the screen content model, a per-list budget source and the budget loader on `StatsService`.
- Design system: icons, a stronger metric tint, calm and neutral tones, shared header views (the Dashboard now uses them too), item state pill, priority bars, group header, toast, a generic view-mode switch with a separate list item-view store, skeletons, a gallery column rule.
- Screen: `ListDetailView` rewritten onto `ListDetailBody` (header with adaptive stat cells, Detailed, Compact and Gallery item views, empty states, items-unavailable state, stale banner), the List actions sheet, the Members sheet (no Leave button), destructive confirmation sheets for Archive and Leave, screen-level co-owner removal, and the record-purchase quick sheet with the server-driven "Check your budget" step and the "Purchase recorded" toast. Old inline cards, counts, badges and sections were removed.
- Priority copy: forms and Item detail say 1 is the highest priority and show the word.
- Test lanes: scenario hosts and screenshot packs (gallery, list body, sheets, purchase, states), 24 spec scenarios (LST-1 to LST-24) and the logged gaps as runtime UI tests in the mock lane, fixture hooks for failures, lost responses and budget warnings.

## Verification (honest status)

- Unit tests: 6,675 passed, 0 failed, 0 skipped at LST1-10 (implementer's `scripts/test.sh`); `scripts/verify.sh` ended `=== verify: OK ===` after each story commit (run by the Orchestrator after every commit from LST1-6c on).
- UI tests: NOT green. Known red (not chased): `DashboardDensityUITests/testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity`, `DashboardStateUITests/testDSH11_loading_skeletonThenContent`. Intermittent: `DashboardStateUITests/testDSH10_...`, `DashboardAccessibilityUITests/testDSH14_...` (B-7). The system "Save Password?" sheet swallows the first list-opening tap on each simulator clone, almost deterministically on this branch, and sometimes later taps (backlog B-5, B-5b): new tests such as `ListDetailStatesUITests/testLST10_...`, `ListDetailScreenUITests/testBuyOpensRecordPurchaseForThatItem` and `ItemStatusIdentifierUITests` fail only when first on a clone or when the sheet intervenes. The last whole-plan Full run (LST1-9): 134 passed, 2 failed, 2 skipped (LST-10, first on its clone, and `DashboardScrollKeptUITests/testDSH12_scrollPositionIsKeptWhenTheDensityChanges`, which failed alone and passed after a primer test).
- The Screenshots plan was never run (by rule: once, when you say the list detail category is complete). Therefore nothing in the sheets, the purchase flow, the states or most of the dark and large-type views has been looked at by eye. What was looked at: the 5a to 5c components in a gallery (normal size and largest text, light and dark) and the list body scenarios (normal size, many largest-text shots).
- Not run: the E2E lane (backlog B-8), the Smoke flake check `--repeat 5`.

## Decisions for the design chat

1. Archive and Leave wording (defaults): `The list becomes read-only for everyone. It cannot be restored. What is already on it stays.` and `You will lose access to this list. To get back in, someone has to add you again.` ("What is already on it stays." is vague).
2. "Record anyway" is a cranberry fill (spec 8 asks for it) while the design language says cranberry fill only inside the destructive sheet; the exemption is exactly one file. Also: should it carry a destructive VoiceOver role?
3. A cost the parser rejects ("1,234.50", 1,000,000 and above) silently leaves the button at "Enter the total cost".
4. Should the owner see pending invites in the Members sheet (it lists active members only)? Did D10 mean a per-member Remove inside Edit list (today only in the Members sheet; Edit list keeps Remove co-owner)?
5. Layout and polish: circle buttons and the Buy button scale to about 125 pt at the largest text size (header about two screens tall, rows about 440 px); avatar tile vertically centred against a three-line title; gallery cards of different heights in a row; a bare "·" can start a wrapped meta line; group tile radius 8 versus "icon tiles 13"; Wrapped (cocoa) looks like Already bought in light mode; a no-tone sentence uses the "done" check icon; the list switch's Detailed glyph is the Dashboard's Compact glyph; the skeleton has no stat-cell row; neutral and Archived chips are pale in light mode. Also not seen by eye: the quick sheet's budget step staying visible with a spinner while "Record anyway" is in flight (fixed in code, unit-tested only).
6. Blind co-owner of someone else's list (Carl on F): sentence "Add items to NAME's list" / "Manage this list." is in the spec (rule 0); product to revisit (B-3). Rule 8 reads "All 1 items on NAME's list are covered" for one item.

## Anything the API team must do

- Document the priority direction in the contract (1 is the highest).
- Optional, when convenient (B-1): refuse adding items and recording purchases on archived lists server-side, and return item `canEdit` and `canDelete` false there (spec 12.3); the iOS client hides plus and Buy on archived lists as a deliberate deviation from L16 until then.
- The list screen's spend and limit come from the per-recipient, per-year budget row, so "spent" covers every list for that recipient and year, not just the open list (accepted; a per-list spend would need an API field).
- Per-purchase `wrapped` is in revision 51 and not surfaced on iOS yet (reserved states; version 1 never sets Wrapped or Gifted).

## Open items (backlog)

`Docs/backlog.md`: B-1 server-side archived-list rule, B-2 "Purchases on this list" (future), B-3 blind co-owner product rule, B-4 DSH11 timing fragility, B-5 and B-5b Save Password sheet, B-6 dead types left after the rewrite, B-7 DSH10 and DSH14 intermittents, B-8 E2E lane, B-9 session-end teardown with sheets open.

## Process notes

- `swiftui-expert-skill` could not be used by the implementer subagents (the Skill tool was not available to them): a CLAUDE.md deviation across the UI stories.
- Several subagents slipped on command habits (`cd`, heredocs, `for` loops, background polling loops that blocked a report for a day); the Orchestrator also used `cd` twice. Package.resolved shows an Xcode re-resolve and was kept out of every commit.
- A stale package cache under `/tmp/ct-derived` broke builds once and was cleared by hand.

## PROGRAM.md section 9 (one line)

LST1 done 2026-12-04 (unpushed, `feat/lst1-list-detail`, 18 commits): List detail rewritten to spec 02 (header with sentence and stat cells, three item views, actions, members and confirmation sheets, record-purchase quick sheet with server-driven budget check and toast, blind-view privacy, fixtures and 24-scenario UI matrix); unit tests green, verify OK, UI plans not green (known red, B-5/B-5b/B-7 intermittents), Screenshots plan not yet run; design-chat questions and API asks in the iOS handoff.
