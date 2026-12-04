# LST1 Gate 1: List detail (spec 02)

Source: `Docs/design/ios-spec-02-list-detail.md` (draft v1) and the audit `Docs/reports/LST1-0-data-feasibility.md`. Branch `feat/lst1-list-detail`, from main. One commit per story. Contract: CONFORMANT, decisions revision 51 (synced, commit ccdbef7).

## Decisions (Brian, 2026-12-01)

| # | Decision |
|---|---|
| D1 | Contract re-synced to revision 51 (done). |
| D2 | Archived lists show only the Archived chip: rules 6 and 9 and the limit cell never apply to them. Archived chip on every archived list. |
| D3 | If the list is for the logged-in user they are its owner and get the solo-owner (recipient) treatment, never "co-owner". Blind co-owner of someone else's self list (Carl on F): flat ITEMS list with plus, Edit list and Members; headline "Add items to NAME's list", supporting line "Manage this list." Product to revisit (backlog B-3). |
| D4 | Surprises count in totals. BOUGHT cell and rule 8/10 counts use item-level totals including surprises (2 items bought plus someone's surprise = 3 bought). BOUGHT group still excludes surprises (they sit under SURPRISES). BY YOU = items bought by the logged-in user on this list, from `Item.quantityPurchasedByMe` (P27); counts only items with a purchase by the caller in purchased, wrapped or gifted state so it never exceeds BOUGHT. |
| D5 | Option A: client hides plus and Buy on archived lists (deviation from L16, recorded in `Docs/backlog.md` B-1). API enforcement is not taken on now. |
| D6 | Show Leave from `canLeaveList`, including viewers. LST-8 wording becomes "no menu actions except Leave". |
| D7 | Header and cells use the per-person budget only. The purchase panel keeps both levels (server-driven). |
| D8 | Priority map 1-3 High, 4-6 Medium, 7-10 Low (1 is highest). Fix the Add/Edit item priority copy ("1 = Low" is wrong). |
| D9 | Over-purchase is an inline note, not a dialog. |
| D10 | Keep per-member Remove and the Remove co-owner button in Edit list. |
| D11 | "Purchases on this list" is a future enhancement (backlog B-2), not built. |
| D12 | List `theme` stays as-is (quiet line under the meta line when non-empty) until the design chat decides. |
| D13 | Keep `listDetail.root` as the scroll root; add the spec's `list.*` identifiers; retire the other old ones. |

## Contract slice

Reads: `GET /lists`, `GET /lists/{id}` and its items (including `Item.quantityPurchasedByMe`, P27), `GET /stats?year=<list.year>` for the recipient's limit and spend. Writes (existing): `POST /items/{id}/purchases` with the `confirmation_required` 200 flow, archive, leave, remove co-owner, add member. No new endpoints. API models come from the generated client and are mapped at the repository boundary; none hand-written. Flags (from audit): `gift` = `canSeeGiftActivity`, `add` = `canCreateItem`, `offAdd` = `canAddOffList`, `offSee` = `canSeeOffList`, `members` = `canSeeMembers` / `canManageMembers`, archive = `canDeleteList`, leave = `canLeaveList`, co-owner Remove = `canSetCoOwner`, buy = `canPurchase`. UI visibility never comes from roles. Blind views never receive or render status, counts, spend, who bought, or surprises. A 404 is "not found".

## Acceptance criteria

The spec 02 sections 2 to 10, test scenarios LST-1 to LST-24 (lanes as listed in the spec), identifiers from section 13, plus the decisions above. Specific points where the code departs from the spec text:

1. Step two of Record purchase is driven by the server's `confirmation_required` response, not client arithmetic.
2. Archived: Archived chip, no plus, no Buy, no limit state (D2, D5); Leave and Members follow the flags.
3. Menu rows follow the flags (section 6 mapping above); no "Purchases on this list" row.
4. Blind co-owner view per D3; recipient/solo-owner view per D3.
5. Sentence rule 8 uses `purchasedCount == itemCount`; rules 6 and 9 current-year only, not archived; rule 10 counts include surprises.

## Stories and weight

| Story | Content | Weight |
|---|---|---|
| LST1-1 | Data layer: carry `quantityPurchasedByMe` through the repository to the domain `Item`; regenerated client builds; mocks updated | Full (generated client / repository) |
| LST1-2 | Pure flag logic: view kind (shopper, member, recipient, viewer, blind co-owner), menu rows, plus/Buy visibility incl. archived rule | Full (capability-flag-driven UI) |
| LST1-3 | Item logic: grouping, sort (priority then name), pills, priority map and words | Solo |
| LST1-4 | Sentence (rules 1-10 plus D3 copy), stat cells, tones incl. calm | Solo |
| LST1-5 | Tokens and components: stronger metric tint, pill, priority bars, group header, toast, item-view store and switch, extract Dashboard's header views | Solo |
| LST1-6 | `ListDetailView` rewrite: header, groups, Detailed/Compact/Gallery rows, states, identifiers, retire old cards, migrate pinned tests | Full |
| LST1-7 | List actions sheet and Members sheet; Archive and Leave confirmations | Full |
| LST1-8 | Record purchase quick path, `confirmation_required` step two, inline over-purchase note, toast | Full |
| LST1-9 | Fixtures and UI tests (Mock and Fixture lanes, E2E additions), `ui-test-conventions.md` table | Solo |
| LST1-10 | Priority copy fix in Add/Edit item form | Solo |
| End | Package handoff and per-story reports | n/a |

Order: 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, handoff. Gate 2: convention-reviewer on every story; acceptance-reviewer on the full-path stories.

## Scope (files and folders)

- Features/Lists (Views, ViewState, Repositories, Services), Features/Items (Components, Repositories, mapping), Features/Purchases (Views, ViewState), Features/Dashboard/Components (extract shared header views only), DesignSystem (tokens and components), App/UITestSupport and mock repositories, `ChristmasTrackerTests`, `ChristmasTrackerUITests`, `Docs/process/ui-test-conventions.md`, `Docs/reports`, `Docs/handoffs`.
- Out of scope: backend or contract changes, "Purchases on this list", per-item Wrapped/Gifted setting (reserved), Dashboard behavior, anything under `contract/`.

## New interfaces: yes

Pure types with injected `DateProviding`: `ListDetailViewKind`, `ListDetailActions` (menu rows, plus/Buy visibility), `ListDetailSentence.make(...)`, `ListDetailStats`, item grouping and `ItemPill`, priority map. Item-view mode store separate from the Dashboard's. Exact signatures are fixed by the test-writer's Gate 1 addendum at the start of each story.

## Risks and open verification

- Mock `MockPurchaseRecorder` may not update mock item status and counts after a purchase (LST-16 Mock lane depends on it); check in LST1-9.
- Whether `LaunchStateResetting` clears the new item-view key; Dashboard's has the same question.
- Public-list visibility on the E2E instance is still unverified.
- SF Symbol availability of the spec 14 names is unchecked.
- Spec 02 cites `Docs/process/ios-ui-testing-proposal.md`, which does not exist; the lane model is `ui-test-conventions.md`.
