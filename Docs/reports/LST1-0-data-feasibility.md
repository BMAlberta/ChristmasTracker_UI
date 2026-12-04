# LST1-0: List detail data feasibility audit

Branch `feat/lst1-list-detail` (from main, after PR #55). Audit only: no production code, tests, scripts, project files or `Docs/contract-issues.md` changed. Contract: STATUS CONFORMANT, decisions revision 41, spec sha 43800da4ba32, synced 2026-11-15. Sources read from disk: spec `Docs/design/ios-spec-02-list-detail.md` (v1 draft), `ios-design-language.md` (v2.1), `ios-spec-01-dashboard.md` (v2.3), `review-dsh1-2026-12-01.md`, `contract/STATUS.md`, `contract/openapi.json`, `Docs/DECISIONS.md` (rev 41), `Docs/privacy-matrix.md`, `Docs/client-guide.md`, `Docs/process/*`, and the code named in the brief. For cross-checks I also read the API repo working tree (`API_rewrite/Docs/DECISIONS.md` rev 51, `client-guide.md`, `ios-catch-up.md`, `src/services/item.service.ts`, `seed-people.md`) and `web-ui/src`; those are NOT authoritative for iOS until a human runs `scripts/sync-contract.sh`. Nothing was run (no build, simulator, server): every statement about live data is "from docs, to verify".

## 0. Headline finding: the iOS contract is 10 revisions behind the backend

The backend is at decisions revision 51 (2026-11-24); `contract/` is at revision 41. Three revisions matter to this screen and none is in `contract/openapi.json` (grep `quantityPurchasedByMe` finds 0 hits in `contract/openapi.json` and `Docs/client-guide.md`):

- **P27 (rev 45):** `Item.quantityPurchasedByMe` (caller's own purchased quantity, present only when `canSeeGiftActivity`, absent for blind callers). This is exactly the "per-item mine" ask of spec 12.2. The server rule: `status` decides first; `PURCHASED` and mine > 0 is "Purchased" (spec: "Bought by you"), `PURCHASED` and mine = 0 is "Unavailable" (spec: "Already bought"), `PARTIAL` stays `PARTIAL` whatever mine is (`API_rewrite/Docs/DECISIONS.md` P27; `client-guide.md` 7.5 there, line 701).
- **S20/S21 (rev 50):** `Purchase.wrapped`/`wrappedAt` (purchaser only, never changes item status); `PATCH /items/{id}/status` and `Item.canUpdateStatus` removed; nothing in V1 sets item status `WRAPPED`/`GIFTED` (enum values stay). This confirms the spec's "Wrapped and Gifted are reserved".
- **Client guide rev 51:** `GET /items/{id}` `purchases` is the caller's own purchases only; the key is absent for blind callers.

Per CLAUDE.md I did not run the sync. This needs the human (see decision D1). Everything below marks which verdicts are valid on the current contract (rev 41) and which need the re-sync.

## 1. Data feasibility

Requests the screen needs on the current contract: `GET /lists/{id}` (via `ListService.loadListDetail`, detail with `members` when `canSeeMembers`), `GET /lists/{listId}/items` (via `ItemService.loadItems`), and, for shoppers and members only, `GET /stats?year=<list.year>` (via `StatsService.load(year:)`, `statsByYear[year]`). Already domain-mapped: `ListDetail` (Core/Models/ListDetail.swift), `ListItem` (Core/Models/ListItem.swift), `StatsYear`/`StatsRecipientBudget` (Features/Statistics/Domain/StatsYear.swift). Money is `Decimal` throughout.

### 1.1 Prototype flags to API flags (question 1)

`ListCapabilities` (Core/Models/ListCapabilities.swift:13-24) holds all 12 server flags. Names verified against openapi.json: `CapabilityFlags` line 447 (6 flags) and `ListSummary` line 484 (6 more; `canSetCoOwner` 567, `canLeaveList` 571).

| Spec flag | Real flag(s) | Derivation needed | Verdict |
|---|---|---|---|
| `recipient` | `isRecipient` | none | GO |
| `gift` | `canSeeGiftActivity` (a dedicated flag exists; spec 2 says "derived or dedicated, to confirm": it is dedicated, no derivation) | none. Do NOT derive from `canPurchase && !isRecipient` | GO |
| `buy` | `canPurchase` | spec also hides Buy on archived lists and when status is not AVAILABLE/PARTIAL: that is client logic on top (see D5 for archived) | GO |
| `add` | `canCreateItem` (owner, co-owner blind or not, member) | none. Note a blind co-owner has `add` true but `gift` false | GO |
| `offAdd` | `canAddOffList` (ACTIVE MEMBER-role only; the server derives `offList` on create, P21) | none | GO |
| `offSee` | `canSeeOffList` | use it (not `gift`) to decide whether the SURPRISES group can exist | GO |
| `editList` | `canEditList` (false on archived lists, L16) | Edit row only | GO |
| `members` (see) | `canSeeMembers` (false for VIEWER and PUBLIC non-member) | Members menu row and sheet | GO |
| `members` (manage) | `canManageMembers` (add/remove other members; false on archived) | "Add a member" button, per-member Remove | GO |
| (archive) | `canDeleteList` (spec says `editList`; the server flag for `DELETE /lists/{id}` is `canDeleteList`, identical today) | use `canDeleteList` | GO with adjustment |
| (leave) | `canLeaveList` (ACTIVE member or viewer, any list status) | spec derives "not editList and not recipient"; use the flag. See D6 (viewer menu) | GO with adjustment |
| `coOwner` | no flag. `ListDetail.coOwner` plus the caller's id | `coOwner?.id == authenticationService.currentUser?.id`. Do not use `myRole` (CLAUDE.md; ListArchiveScanTests:176 bans `.myRole` in ListDetailView) and do not use `canEditList && owner.id != me` (false on archived lists). An id comparison is not a role read | GO with adjustment |
| (co-owner Remove) | `canSetCoOwner` (owner only; `DELETE /lists/{id}/co-owner`, L15) | spec 9 says "the owner (and any user who can edit) sees Remove": wrong, a co-owner has `canEditList` and `canManageMembers` but not `canSetCoOwner` (L12). Use `canSetCoOwner`. The note "Only the owner can remove a co-owner." shows when `canManageMembers && !canSetCoOwner && coOwner != nil` | GO with adjustment |

All 12 flags are used; none is unmapped. Single place to compute them: a new pure `ListDetailAudience` (or similar) built from `ListCapabilities`, like `ListPermissions`/`ItemPermissions` (ListPermissions.swift:17, ItemPermissions.swift). Existing `ListPermissions` lacks `canSeeGiftActivity` as public, `canCreateItem`, `canAddOffList`, `canSeeOffList`, `isRecipient`, `canPurchase`; `ItemPermissions` has the item ones. Extend one, do not add a third.

Four views from flags (never from role):

| View | Flag rule | Notes |
|---|---|---|
| Recipient | `isRecipient` | blind; flat YOUR ITEMS |
| Gifting (Shopper and Member) | `canSeeGiftActivity` (implies `canPurchase` today) | three groups; plus label "Add a surprise gift" when `canAddOffList` |
| Flat other (Viewer) | `!isRecipient && !canSeeGiftActivity` | flat ITEMS. Includes VIEWER-role member and PUBLIC non-member |
| Blind co-owner of a self list | same flags as "Flat other" but `canCreateItem` and `canEditList` true (seed Carl on Fiona's list F; mock `blindCoOwnerList`, MockListRepository.swift:544) | NOT one of the spec's four views. Spec rule 3 ("You're following this list") would be wrong for them. See D3 |

### 1.2 Per-item "mine", Bought by you, BY YOU (question 2)

| # | Item | Finding and evidence | Verdict |
|---|---|---|---|
| 1.2.1 | Does `GET /lists/{listId}/items` give per-item caller purchase info on the current contract? | No. `Item` (openapi.json:682) has `status`, `quantityPurchased`, `quantityRemaining` (775), all aggregate over every buyer (P24), and nothing about the caller. | Blocked on rev 41 |
| 1.2.2 | After re-sync (rev 45+) | `quantityPurchasedByMe` per item, absent (not null, not 0) for blind owner/co-owner, recipient, VIEWER, PUBLIC non-member. Reveals only the caller's own total. Leak check: the field is gated by the same `canSeeGiftActivity` as `quantityPurchased`, so a blind or viewer response carries no purchase information of any kind, and `status` is forced to AVAILABLE (client-guide 6.2-6.4). | GO after human re-sync (D1) |
| 1.2.3 | Fallback without re-sync | `GET /purchases?listId=<id>` returns the caller's own purchases only (T3; privacy-matrix line 60: viewer gets 200 empty, others own only). The contract has `listId` and `itemId` query params (listPurchases, openapi.json:4783) but the app never sends them: `makePurchaseHistoryQuery` (Features/PurchaseHistory/Repositories/PurchaseHistoryMapping.swift:16-26) deliberately drops them, `PurchaseHistoryFilter` has no `listId`, and the repository does not carry `filteredTotal`. Cursor pagination (limit 1..100, default 50). Mine per item = sum of `quantity` by `row.itemId`. Also returns purchases on soft-deleted items (client-guide 7.4 "deleted items still count"), so intersect with the visible items. Needs a repository-layer change (full pipeline) and an extra paginated round trip per screen load and per refresh. Worse than P27 in every way except availability. | GO with adjustment (only if D1 is "no") |
| 1.2.4 | "Bought by you" pill | `status == .purchased && mine > 0`. "Already bought": `status == .purchased && mine == 0`. `.partial` is outlined "n of m bought" whatever mine is (n = `quantityPurchased`, m = `quantityRequested`), matching P27. Spec 5.3 is silent on a partial item you contributed to: P27 says it stays "Partial". Wrapped and Gifted pills come from `status` and need no mine. Never render any pill when `!canSeeGiftActivity`. | GO |
| 1.2.5 | BY YOU cell | Count of items with `mine > 0`. Counting units (sum of mine) or distinct items is a spec gap: the sub line says "item/items", BOUGHT is item-level (P6). A partial item you bought into counts under "any purchase" but not in BOUGHT, so BY YOU could exceed BOUGHT. Recommend distinct items with `status in {purchased, wrapped, gifted}` and `mine > 0` so BY YOU never exceeds BOUGHT (D4). | GO with adjustment (decision) |
| 1.2.6 | BOUGHT cell | `ListDetail.purchasedCount` of `itemCount` (P6: PURCHASED/WRAPPED/GIFTED items by everyone, includes visible surprises). Nil for blind and viewer, which is also when the cells do not show. Compute from the items array instead if group counts must match the cells (D4). | GO |
| 1.2.7 | Spec claim "the server never says who" | On rev 41 `GET /items/{id}` returns a `purchases` array of `PurchaseSummary` with `purchaser` (ItemDetailState builds `purchaserName`, ItemViewState.swift `PurchaseRowState`), so Item detail names buyers on rev 41. Rev 51 narrows the array to the caller's own purchases. The list response never names buyers, so the list screen can honour the spec on both revisions. Not a privacy leak (gift-activity callers only). Spec wording only. | GO |

### 1.3 Spend and limit for this list; the year rule (question 3)

- **Source:** `StatsService.load(year: detail.year)`, then `statsByYear[year]?.budget?.recipients.first { $0.recipientId == detail.recipient.id }` gives `budget` (limit), `spent`, `remaining` (StatsRecipientBudget, StatsYear.swift). `spendByRecipient[]` gives spend when no budget row exists. One source for the SPENT cell and rules 6 and 9; it is the same ledger the server uses for the confirmation warning (S7: budget year = list year; S12). Stats are per year and per recipient, and L5 allows one list per recipient per year, so recipient-year spend is this list's spend. `GET /purchases?listId` `filteredTotal` would be an alternative but is not carried by the mapping (1.2.3). Cache invalidation after a purchase already exists (`PurchaseRefreshPlan.invalidateSpending`, `SpendingCacheInvalidator`).
- **Limit exists** = a `budget.recipients[]` row for `recipient.id` (the stats `budget` is nullable, per-recipient rows may be missing). The total budget (`budget.totalBudget`) is NOT part of this spec, yet the server also warns at the `total` level (BudgetOverageWarning `level`). Spec rules 6 and 9 and the "Check your budget" panel only speak of NAME's limit; the real panel must handle both levels (see 1.6). Verdict: GO with adjustment.
- **Rules 6 and 9 inputs:** over = `spent > limit` (overage `spent - limit`, spec "$X over", limit `$L`, spent `$S`); near = not over and `spent * 10 >= limit * 9` in `Decimal`, N% rounded down, `$X left` = `limit - spent`; guard `limit == 0` (no division, treat as no limit state, same guard as DSH1-0 1.3). Both only when `detail.year == current year` from `DateProviding` (Core/Configuration/DateProviding.swift, exists). Older-year lists: SPENT cell shows the amount from that year's stats with sub line "on this list" and no limit.
- **Gate:** load stats only when `canPurchase` (shopper or member). Recipient, viewer and blind co-owner never need it and the header shows no spend for them. Stats cover the caller's own purchases only (T3), so even a stray call leaks nothing.
- **Failure:** a stats failure must not break the screen. Show cells without the limit state and no spend (or the stale banner), never invent numbers. Spec silent; propose: SPENT cell shows "-" and the sentence falls to rule 10.
- **Archived plus current year:** see D2 (rules 6/9 vs LST-9).

Verdict: GO with adjustment (year rule is the Dashboard's, 1.8 of DSH1-0; decisions D2, D7).

### 1.4 State sentence inputs, rules 1-10 (question 3)

| # | Inputs | Source | Gaps |
|---|---|---|---|
| 1, 2 | `isRecipient`, item count > 0 | `capabilities.isRecipient`, `items.count` of the ITEMS ARRAY (not `itemCount`: it is absent for the recipient, P3) | none |
| 3 | viewer | `!isRecipient && !canSeeGiftActivity` | wrong for the blind co-owner (D3) |
| 4, 5 | `items.isEmpty`, `canCreateItem`, `status == .archived` | array and flags. Spec says chip "Archived" when archived | Rule 1/2/3 win over archived, so an archived recipient or viewer list shows no "Archived" chip. Spec 7 and LST-9 want one. D2 |
| 6 | year == current year, limit exists, `spent > limit`, recipient name | 1.3 | order: rule 6 sits above rule 7, so an archived current-year list that is over would show Over budget, against LST-9/LST-24 ("no limit state"). D2 |
| 7 | `status == .archived` | `detail.status` | none |
| 8 | all items bought; N | `itemCount > 0 && purchasedCount == itemCount` (consistent with Dashboard "NOTHING LEFT TO BUY", DSH1-0 1.6) or "STILL TO BUY group empty". The two differ when an unbought surprise exists (group excludes surprises, counts include them). Copy "All N items" needs N = total items | D4 |
| 9 | 90% rule | 1.3 | none |
| 10 | open count N, top-priority open item | N = `itemCount - purchasedCount` (open = AVAILABLE + PARTIAL, includes surprises) vs the STILL TO BUY group count (excludes surprises): can disagree. Top item = lowest `priority` number among open items, tie by name (spec sort). Name text comes from item data the caller may already see; never for blind views (rule 1-3 precede) | D4 |

All 10 rules are computable with no new API data. Implement as one pure `ListDetailSentence.make(...)` (like `DashboardSentence.make`, Features/Dashboard/ViewState/DashboardSentence.swift) with Decimal, a fourth "calm" tone (DashboardTone is only none/warn/alert, DashboardSentence.swift:11; rule 8 is "calm" with chip "All bought"), and `NonBreakingText.spoken` for amounts. Verdict: GO with adjustment (decisions D2, D3, D4).

### 1.5 Grouping and privacy of blind views (question 4)

| # | Item | Finding | Verdict |
|---|---|---|---|
| 1.5.1 | Groups from `status` and `offList` | STILL TO BUY = `!offList && status in {available, partial}`; BOUGHT = `!offList && status in {purchased, wrapped, gifted}`; SURPRISES = `offList` (any state). This is exactly what `ItemListState` does today (ItemViewState.swift: "Available", "Purchased", "Off-List") minus the titles, so the grouping logic is reusable with new titles and order. | GO |
| 1.5.2 | Recipient, viewer, blind co-owner | Server returns every item with `status: AVAILABLE`, no `updatedAt`, no `quantity*` keys, no off-list items (client-guide 6.2-6.4; PUBLIC non-members get no off-list items). Existing code already collapses to one "Items" section when `!canSeeGiftActivity` and sets `statusMarker` nil (ItemViewState.swift ItemRowState init). The new rows must keep that: no pills, no "Qty n of m", no state words in the accessibility label, no empty slot. | GO |
| 1.5.3 | A defensive filter | `ItemPermissions.visibleItems` drops `offList` when `!canSeeOffList` (ItemPermissions.swift). Keep. | GO |
| 1.5.4 | Counts and headings | Group header counts "n" only for gifting views. `itemCount`/`purchasedCount` are nil when blind (mapListSummary nils them). Do not show "YOUR ITEMS (n)". Spec 5 does not either. | GO |
| 1.5.5 | Recipient's own purchases on someone else's list | Not possible for a recipient (403 `CANNOT_PURCHASE_OWN_LIST`, privacy-matrix line 58). | GO |
| 1.5.6 | Sort | Spec: priority then name. Server returns `priority asc, createdAt asc` (`API_rewrite/src/services/item.service.ts:214`). Client must sort itself (stable by name, then id); decide on added date (spec 12.8). | GO with adjustment |

### 1.6 Priority field range and mapping (question 5)

- Wire: `priority` integer 1..10 required on `Item` (openapi.json:682 block), query filter `priority` 1..10. Domain: `ListItem.priority: Int` (ListItem.swift:35).
- **Direction is not stated anywhere in the iOS contract, DECISIONS rev 41 or the client guide.** Only `Docs/PRD.md:322` says "1-10 (1 = highest), default 5". Server evidence: `orderBy priority asc` (item.service.ts:214) puts 1 first. Web evidence: `web-ui/src/components/lists/AddItemModal.tsx:406-420` and `ItemDetailsModal.tsx:171` map 1-3 High, 4-6 Medium, 7-10 Low.
- **The spec's provisional map (1-3 High, 4-7 Medium, 8-10 Low) disagrees with the web (4-6 Medium, 7-10 Low).** Recommend adopting the web map so one family sees one answer on both clients (D8).
- **Existing iOS defect:** the Add/Edit item form says "1 = Low priority, 10 = High priority" (Features/Items/Components/ItemFormFields.swift:60), the opposite of the PRD, server sort and web. A user who follows that hint adds high-priority items as 10 and they sort last and show as "Low" in the new rows. Must be fixed in the same package (one-line copy and the stepper semantics, or a words picker like the web). Proposed contract-issue row below (docs gap) plus an iOS bug.
- Three-bar glyph: High 3 bars, Medium 2, Low 1; word beside it; no SF Symbol (spec 14) so draw three capsules, scale with `@ScaledMetric`. Verdict: GO with adjustment (D8).

### 1.7 Record purchase quick path (question 6)

Everything the sheet needs exists in Features/Purchases, built for Item detail:

- Service: `PurchaseService.recordPurchase(itemId:draft:confirmationToken:)` (Services/PurchaseService.swift) over `PurchaseRecording.createPurchase` (`GeneratedClientPurchaseRepository`, instrumented). Domain: `PurchaseDraft` (quantity, `Decimal` total, optional store/notes/confirmation/tracking), `PurchaseOutcome` = `.created(RecordedPurchase)` or `.confirmationRequired(warnings:token:)` (200 with `status: confirmation_required`, token redacted in all descriptions). `BudgetWarning` has `level` (recipient/total), limit, currentSpent, purchaseAmount, overage.
- State machine: `RecordPurchaseFlow` (editing, submitting, awaitingConfirmation with 270 s lifetime vs the server's 300 s, expired, recorded, failed incl. `.unconfirmed` for a lost response), `RecordPurchaseModel` (`recordTapped`, `confirmBudget`, `editDetails`, over-purchase prompt, `finish: RecordPurchaseFinish` = recorded, itemGone, cancelled, checkItem), `RecordPurchaseFormState`, `BudgetWarningPanelState` ("Record Anyway", "Edit Details", "Cancel"), `RecordPurchaseItemSummary` ("Requested: n", "n remaining").
- Views: `RecordPurchaseView(item:context:onFinish:)` is a navigation-stack `Form` ("Record Purchase" title, Stepper, TextField "Total cost", optional Details section, `BudgetWarningPanel`). It is presented from `ItemDetailView` (Items/Views/ItemDetailView.swift:317) and `AddItemView` (186); on finish `PurchaseRefreshRunner` runs `PurchaseRefreshPlan` (item detail, items, list detail, invalidate spending).
- Post-record update in place: the plan already refreshes list detail and items, so the header cells, pills and group update. The List screen must call the same runner (do not write a second one). Then the toast "Purchase recorded" (no toast component exists: design language 5.13; DesignSystem has none, a new small component is a gap).

What is reused versus restyled:

| Spec 8 element | Existing | Action |
|---|---|---|
| Quantity stepper, cost field, optional disclosure | Stepper, TextField, Section "Details (optional)" | restyle (design-language card, "$" prefix, disclosure instead of a section) |
| Primary "Enter the total cost" while disabled | `model.canTapRecord`, title "Record Purchase" | label rule new, same gate |
| "More than the k still open" note | `isShowingOverPurchasePrompt` confirmationDialog (`overPurchasePrompt`) | the spec makes it an inline note and still allows it; the existing code asks a confirmation dialog. Decide (D9) |
| "Check your budget" step, "Record anyway" / "Change the amount" | `BudgetWarningPanel` ("Record Anyway", "Edit Details", "Cancel"), driven by the server's 200 `confirmation_required` | **Drive step two from the server response, not from client arithmetic.** Spec 8 says the client predicts "spend plus cost exceeds the limit" and shows the step instead of recording. That would diverge from the server (the server also checks the total budget, binds the token to the amount and to the buyer's spend, S12, and ignores a stale token). A client-side pre-check also cannot produce a `confirmationToken`. Copy changes only. Spec text must be corrected: the panel appears after the first submit, nothing is recorded until "Record anyway". |
| Errors in the sheet with the standard banner | `InlineErrorBanner` inside the Form | reuse |

Rules to keep: `confirmationToken` never logged (already redacted); money `Decimal` with at most two places; `quantity` is not capped by the server (P24), the form must not cap it; `PurchaseError.unconfirmed` path (Check Item / Record Again) must survive the restyle (UnconfirmedPurchaseViewScanTests:83-110 pins the view wiring). Verdict: GO with adjustment (full pipeline: purchase and budget confirmation).

### 1.8 Menu rows (question 7)

| Row | Backing | Exists today | Verdict |
|---|---|---|---|
| Edit list | `canEditList` | `EditListView(list:)` sheet from toolbar button `listDetail.editButton` (ListDetailView.swift:56-63, 66-68) | GO (move to menu) |
| Members | `canSeeMembers`; roster from `ListDetail.members` (absent, not empty, when `canSeeMembers` false: P22) | `MembersSectionState(detail:)` rows (owner, co-owner, members; `canRemove` per `canManageMembers`), `MembersSectionView` inline, confirmations `MemberRemoveConfirmation`, `LeaveListConfirmation` | GO (turn inline section into a sheet; keep `MembersSectionState`) |
| Add a member | `canManageMembers` | `AddMemberView(listId:)` sheet, `ListService.addMember` (line 753); email + role member/viewer | GO |
| Remove co-owner | `canSetCoOwner`, `DELETE /lists/{id}/co-owner` (L15) | `ListService.removeCoOwner(listId:)` (line 532) and `CoOwnerRemoval`/`CoOwnerRemoveConfirmation` used by EditListView (`editList.removeCoOwnerButton`) | GO (second entry point on the sheet; keep the Edit form one or move it, D10) |
| Remove a regular member | `canManageMembers`, `DELETE /lists/{id}/members/{userId}` | `ListService.removeMember` (779), per-row Remove with confirmation | spec 9 only draws Remove on the co-owner row; existing code removes any member. Keep unless Brian says otherwise (D10) |
| Archive list | `canDeleteList` (false when archived), `DELETE /lists/{id}` = archive, no restore (L16) | `ListService.deleteList(id:)` (580); `ListArchiveConfirmation` copy; inline button `listDetail.archiveButton` with `confirmationDialog` | GO. Spec says "destructive confirmation sheet"; existing is a `confirmationDialog` pinned by scan tests (below) |
| Leave list | `canLeaveList` (member or viewer, any status) via `DELETE /lists/{id}/members/{myUserId}` | **Yes**: `ListService.leaveList(id:userId:)` (808), `ListDetailView.leaveList()` (uses `authenticationService.currentUser?.id`), `LeaveListConfirmation`. The list is "gone" afterwards (404 on private lists, 6.7), the screen dismisses via `goneListId` | GO |
| Purchases on this list | `canPurchase`; spec itself says "needs drawing before build" | **No filter**: `PurchaseHistoryFilter` has no `listId` (see 1.2.3). Needs a repository change and a design | Deferred (D11) |

Menu shown when any row applies: archived list owner with `canSeeMembers` still gets Members. Viewer: Leave only (D6).

### 1.9 Items and states the spec needs but the API cannot express

- Spec 12.3: item `canEdit`/`canDelete` false on archived lists. Contract says the opposite (P25/L16: "The list status plays no part"). Not buildable until the API changes; the client already drives edit from the item flags.
- Spec 12.5 product images: `Item.imageUrl` exists and `ItemThumbnail` already loads it (Features/Items/Components/ItemThumbnail.swift); the "icon placeholder until images exist" in the spec is already beyond the code. Gallery can use `imageUrl`.
- "Updated just now" after a stale Retry (spec 7): `ListDetailLoadState`/banners exist, the freshness text does not. Cheap, but a gap.
- Time-based state: nothing time-dependent except the year rule; `DateProviding` is injected (DashboardView uses it).

### 1.10 Proposed rows for `Docs/contract-issues.md` (not added)

| # | Endpoint | Contract says | Reality | Proposal |
|---|---|---|---|---|
| P1 | `GET /lists/{listId}/items`, `Item` | `contract/` at revision 41: no per-caller purchase field; spec 02 12.2 needs one | Backend rev 45 (P27) added `quantityPurchasedByMe`; rev 50 (S20/S21) added purchase `wrapped` and removed item status update; `API_rewrite/Docs/ios-catch-up.md` lists the breaking rows. iOS `contract/` is stale | Human re-syncs `contract/` (and Docs/client-guide.md, DECISIONS.md, error-codes.md). Not a server bug. Also check the S21 removal of `updateItemStatus` against any iOS caller before regenerating |
| P2 | `Item.priority` (create, update, list) | integer 1..10, direction undocumented in openapi/DECISIONS/client-guide | Server sorts ascending (item.service.ts:214), PRD says 1 = highest, web labels 1-3 High; iOS form says 1 = Low (ItemFormFields.swift:60) | Backend documents direction (and, ideally, the High/Medium/Low bands) in the Item schema; iOS fixes its form copy |
| P3 | `canCreateItem`, `canPurchase`, item `canEdit`, spec 02 sections 4.1, 5.1, 7 | L16 (client-guide 6.6): "Clients drive the UI from the flags and add no archived-specific rule"; a member can still record a purchase on an archived list | Spec 02 hides plus and Buy on archived lists and asks for item `canEdit`/`canDelete` false there (12.3) | This is a design or product decision, not a server fault: either spec adopts the flags, or the backend sets the flags false on archived lists (a contract change). See D5 |

## 2. Existing code vs spec (question 8)

`ListDetailView.swift` is 447 lines (limit warn 400, error 600; function body 40/60).

| Piece | State today | Action |
|---|---|---|
| Load, refresh, retry, dismissal, stale/error plumbing in `ListDetailView` (lines 77-181): `.task`, `.refreshable`, `refresh()`, `retry`, `refetchDetail/Items`, `ListDetailLoadState`, `ListDetailRefresh`, `ListDetailBannersView`, `FullErrorStateView(what: "this list")`, `goneListId` dismissal, `DismissedLoads` | works, scan-pinned | **Reuse unchanged** (move into a model if the file grows). |
| `archiveList`, `removeMember`, `leaveList`, `hold`, `retryFailedAction`, `FailedAction`, `membersDialog` plumbing (lines 183-237, 347-369) | works | **Reuse**; relocate into the menu/members sheets. |
| Nav bar "List Details" with toolbar Edit | system nav | **Rewrite**: nav bar hidden (like DashboardView `.toolbar(.hidden, for: .navigationBar)`), header gradient with 44pt circles back, menu, plus (`CircleIconButton`, AppIcons has plus/chevron but not menu `ellipsis`, back `chevron.left`, `cart`, `sparkles`, `checkmark`, `archivebox`, etc.). |
| `headerCard`, `ListBadge`, `ListArchivedBadgeView`, role badge, theme row, year/visibility/member-count rows | card | **Remove** from the screen; rebuild as header (title block, meta line, tone chip, sentence). `ListRoleBadge`/`ListBadge` (ListComponents.swift:14) read `myRole` for a badge the spec drops; delete or keep unreferenced (tests pin the file, see below). `theme` has no home in the spec (D12). |
| `statsCard` ("Progress", `ListCountsView`, `listDetail.purchaseCount`) | card + progress bar | **Remove**; replaced by 3 stat cells. `ListDetailState.showsStatsCard/itemCountText/...` become dead. |
| `itemsSection` -> `ItemsSectionView` + `ItemRow` + `ItemRowState` + `ItemListState` | sections Available/Purchased/Off-List, strikethrough for completed, gold "Surprise" box, "Priority n" text, chevron | **Rewrite**: new rows (Detailed, Compact), gallery card, group headers (STILL TO BUY / BOUGHT / SURPRISES), pills, Buy button, priority bars. Keep: `ItemListContext`, `ItemPermissions`, `ItemThumbnail`/`ThumbnailLayout`, price formatting helper, the grouping predicates. `ItemsSectionView` and `ItemListState` (also holds `emptyTitle` copy "No items yet") are replaced; `StatusPill` stays for Item detail but the list uses new pills (D-token). |
| `MembersSectionView` inline card | inline | **Rewrite as sheet**, keep `MembersSectionState`, confirmations. |
| `archiveButton` inline with `confirmationDialog` | inline | **Move** into the menu sheet. |
| Add item (`showsAddItem`, `AddItemView`) | Items-section button | keep sheet, trigger from header plus and empty state. |
| `RecordPurchaseView` | Item detail only | add a second presenter on the list; restyle (1.7). |
| `ItemDetailView` navigation `navigationDestination(item: $selectedItemId)` (line 49) | item row tap | keep; Buy button is a separate element beside the row button. |

### Tests, scans, UI tests and identifiers that pin current behaviour

(all under `ChristmasTracker/ChristmasTrackerTests/` unless noted; "retarget" means the test must be edited with a stated reason, not left red)

Scan tests reading `ListDetailView.swift` or its siblings:
- `Features/Lists/ListViewScanTests.swift:174` (expects `ListDetailView.swift` among scanned names) and `:213` (`listDetail.editButton` sample in the binding patterns; harmless sample, stale).
- `Features/Lists/ListArchiveScanTests.swift:127, 176-179` (no `.myRole` in ListDetailView; archive text scans).
- `Features/Lists/ListDetailRefreshScanTests.swift:119-154`: `ListDetailView` must have `func refresh()` whose body calls `refreshListDetail` and `refreshItems`, a `.refreshable`, and a `.task` body. **Keep these shapes.**
- `Features/Shared/UX1aErrorScanTests.swift:232, 275, 351, 365`: ListDetailView in scope; `ListDetailBannersView.swift`; ListDetailView must use `ListDetailLoadState` (and the banner components).
- `Features/Shared/FullErrorScreensScanTests.swift:42-43`: List detail uses `FullErrorStateView` with noun "this list" in ListDetailView.swift.
- `Features/Shared/DialogScanRealFilesTests.swift:47, 60`: `ListDetailView.swift` among dialog-scanned files; dialogs anchored to a trigger, not a container. New menu/archive/leave dialogs must follow.
- `Features/Shared/DestructiveRealFilesTests.swift:48, 79-83` and `Features/Shared/DialogActionRealFilesTests.swift:63-70`: MembersSectionView's member Remove confirm button must be `role: .destructive`; the scan lists `ListDetailView.swift`, `MembersSectionView.swift`. Renaming/moving breaks the lookup by file name.
- `DesignSystem/ButtonChromeScanTests.swift:185-190`: `archiveListIsBorderedWithDestructiveTint` requires `Button(role: .destructive)` with `.buttonStyle(.bordered)` and destructive tint inside `ListDetailView.swift`. Moving archive into the menu sheet needs this test retargeted to the new file and rule (design language 5.6: destructive actions are plain cranberry text rows outside the destructive sheet).
- `Features/Items/ItemErrorScopeScanTests.swift:103-109`: ListDetailView must not reference the item screen's error or clear method.
- `Features/Children/MembersChildrenViewScanTests.swift:215, 352-358`: ListDetailView must contain `MembersSectionState(` and `isMutating`; MembersSectionView must contain `removeConfirmation(for` and `leaveConfirmation`.
- `Features/Lists/MembersSourceScanTests.swift` (no view reads a membership role; allowlist empty).
- `DesignSystem/SurfaceSourceScanTests.swift:29` (ListComponents.swift archived badge stroke) and `Core/ListRoleBadgeSourceScanTests.swift:26-71` (ListBadge struct in ListComponents.swift): fail if ListComponents.swift is deleted.
- `Features/Items/StatusStyleScanTests.swift:44, 87-100` (ItemRow.swift and ItemDetailView.swift must use `StatusPill(`), `Features/Items/StatusEdgeSourceScanTests.swift:16` (StatusPill, StatusDotLabel), `Features/Items/ThumbnailSourceScanTests.swift:77-86` (ItemRow.swift must contain `ThumbnailLayout.rowThumbnailVisible`). Either keep `ItemRow.swift` meeting these or retarget to the new row file.
- `Features/Items/ItemUIRulesScanTests.swift:236` (sample string only), `Features/Items/DeletedLegacyNamesScanTests.swift` (no legacy names in new code).
- `Features/Purchases/RecordPurchaseViewScanTests.swift:250-321` and `UnconfirmedPurchaseViewScanTests.swift:46-123`: RecordPurchaseView takes `ListItem` and the list context, reports via `onFinish`, is model-driven, no `.alert(`, dialogs attached to a button, no raw styles, banner keeps 44 pt button height, Check Item / Record Again wiring. A restyle must keep these.
- `Features/Purchases/PurchaseRefreshPlanTests.swift`, `Features/Accessibility/AccessibilityIDScanRuleTests.swift` (literal bases for `AccessibilityID.make`).

Unit tests of state that will be superseded or reshaped:
- `Features/Lists/ListDetailStateTests.swift`, `ListArchivedDetailStateTests.swift` (`ListDetailState`: title, subtitle, badge, `showsStatsCard`, count texts, `showsArchivedBadge`).
- `Features/Items/ItemListStateTests.swift`, `ItemRowStateTests.swift` (sections "Available/Purchased/Off-List", row fields `priorityText` "Priority n", `showsOffListBadge`, `isCompleted`); `ItemDetailStateTests.swift` stays (Item detail).
- `Features/Lists/MembersSectionStateTests.swift`, `MembersOwnerRowsTests.swift`, `MembersTruthTableTests.swift`, `MembersConfirmationStateTests.swift`: keep (state survives), extend for `canSetCoOwner` note.
- `Features/Lists/ListDetailLoadStateTests.swift`, `ListDetailRefreshTests.swift`: keep.

UI tests (`ChristmasTracker/ChristmasTrackerUITests/`):
- `UITestIdentifiers.swift:94-106` (`ListDetail.root = "listDetail.root"`, `itemStatus = "listDetail.itemStatus"`, `purchaseCount = "listDetail.purchaseCount"`) and `Pages/ListDetailScreen.swift:12-19` (root, itemStatusMarkers, purchaseCount, `waitUntilVisible`).
- `ItemStatusIdentifierUITests.swift:6, 38-46` (status markers and purchase count must exist when gift activity is visible), `E2E/E2EReadOnlyViewerTests.swift:47, 64-65` (viewer: 0 status markers, no purchase count), `DashboardSectionsUITests.swift:124`, `ArchivedListsUITests.swift:98` (open detail, `ListDetailScreen.waitUntilVisible`), `E2E/E2EWriteListTests.swift` (writes a list; check for archive from detail), `ResetStateUITests.swift`.
- Docs: `Docs/process/ui-test-conventions.md` identifier table.

### New identifier map (spec 13 to ours)

Format is `<screen>.<element>`, literal bases, data ids only via `AccessibilityID.make("base", id:)` (ui-test-conventions.md "Identifiers"). Spec 13 uses `list.*`, `menu.*`, `members.*`, `buy.*` as screens; all follow the convention. Mapping and changes:

| Spec 13 | Ours | Note |
|---|---|---|
| `list.header`, `list.back`, `list.menu`, `list.add`, `list.title`, `list.meta`, `list.chip`, `list.sentence`, `list.stat.bought|byYou|spent` | same strings; keep `listDetail.root` (existing tests) or migrate it to `list.root` and update `UITestIdentifiers`/`ListDetailScreen` | decide once (D13); recommend keep `listDetail.root` as the scroll root and add the spec ids |
| `list.banner.stale`, `list.banner.retry` | same; needs an `InlineErrorBanner` identifier hook (DSH1-0 section 2 found none) | small component change |
| `list.itemView.detailed|compact|gallery` | same; separate store, key e.g. `list.itemView` | |
| `list.group.open|bought|surprises|items` | same | |
| `list.item.<itemId>`, `.pill`, `.buy` | `AccessibilityID.make("list.item", id:)`; `.pill` and `.buy` are suffixes on a data id, which the scan rule does not allow as literals: use bases `list.itemPill`, `list.itemBuy` with `AccessibilityID.make(..., id:)` | rule conflict, adjust |
| `list.empty`, `list.empty.add` | same | |
| `menu.edit|members|purchases|archive|leave` | same | |
| `members.row.<personId>`, `members.remove`, `members.add` | `members.row` via `make`; `members.remove` per row needs an id (`members.removeCoOwner`) | |
| `buy.sheet|quantity|cost|more|submit|cancel`, `buy.warn.confirm|change` | same | |
| Old ids that go away | `listDetail.purchaseCount`, `listDetail.itemStatus` (replace by `list.stat.*` and `list.item.<id>.pill`), `listDetail.editButton`, `listDetail.archiveButton`, `listDetail.addItemButton`, `listDetail.addMemberButton`, `listDetail.leaveButton`, `listDetail.removeMemberButton`, `listDetail.itemsUnavailable` | each UI test and `ListViewScanTests` sample that uses them is updated |

## 3. Token and component gap (question 9)

| Area | Spec | Current | Gap / action |
|---|---|---|---|
| Surprise colour | `m-surprise` #7D4FA0 / #C2A0E0, dashed outline, sparkle, word | `MetricColor.surprise` exists (DesignSystem/Colors/MetricColor.swift, pair identical to PersonHue violet) | **No token gap.** Needs contrast rows in `ThemeContrastPairTests` (text on its tint, icon on surface). Do not use the person hue. |
| Stronger stat tint | 26% light, 22% dark, number mixed 30% toward `text` | `ThemeTint.metric = 0.12` (ThemeColorPair.swift:18); `StatTone`, `StatCell` | add a list-header tint variant (new parameter or `ThemeTint.metricStrong`); contrast rows for the mixed number on the tint |
| Stat cell | label, number, sub line, warn/alert tone | `StatCell`/`StatCellState` (DesignSystem/Components) with `tone` and `toneWord` ("Near limit", "Over budget") | **Reuse**. Third cell "OVER BY / limit $L" and "BY YOU" fit the same state. `toneWord` is Dashboard wording; confirm "Over budget" for the cell |
| Tags/chip | Archived, All bought, Near limit, Over budget | `TagState`/`TagTone` quiet/warn/alert; `viewer`, `coOwner`, `nearLimit`, `overBy` statics | need a calm tone (green tint, `checkmark.circle`) and an "Archived" (clock) tag |
| Header | gradient, snowflake, back/menu/plus row, title block, divider, chip, sentence, cells | `HeaderGradientSpec`, `DashboardHeaderBackground` (private), `DashboardSentenceView` (private), `DashboardHeaderSkeleton` (private), `CircleIconButton` | extract `DashboardHeaderBackground` and the sentence view to shared DesignSystem components (they are `private` in DashboardHeaderView.swift lines 130, 158, 201), then build `ListDetailHeaderView`. Tests pinning the private types: DSH1 header tests |
| Avatar tile | initial in person hue; own list green + gift | `AvatarTile`, `PersonHueAssigning` (persisted, injected via environment, `PersonHue`) | reuse |
| Pills | outlined "n of m bought", green "Bought by you", neutral "Already bought", dashed sparkle "Surprise", cocoa "Wrapped", gold "Gifted" | `StatusPill` draws the old item-status set (Available, Partial, Purchased, Shipped, Wrapped, Gifted) with `ThemeToken` fills (`statusWrapped` is cranberry in code; spec cocoa; DSH1-0 said leave) | new `ItemStatePill` component, tint from `MetricColor.bought/wrap/surprise` and gold fill for Gifted with `text`; keep `StatusPill` for Item detail. Contrast rows for each. `StatusStyleScanTests` pins `StatusPill(` use in ItemRow.swift |
| Three-bar priority glyph | three capsules in person hue, word beside | none | new `PriorityBars` view (+ pure `ItemPriorityLevel` with the map), `@ScaledMetric`, accessibility label includes the word |
| Group header | uppercase label 11.5/0.12em, 24 pt icon tile, count, note ("NAME can't see these.") | design language 5.4 describes it; code has `AppTextRole` section label | new `ListGroupHeader`; item view switch lives on the first one |
| Item view switch | 3-way, icon-only, 44 pt, group labelled "Item view", separate store | `DashboardViewSwitch` (hard-wired to `DashboardViewMode` and `dashboard.*` ids); `DashboardViewModeStoring`, `UserDefaultsDashboardViewModeStore` (key `dashboard.viewMode`), environment `ViewModeStoreKey` | **Separate store**: new `ListItemViewMode` (detailed, compact, gallery) and `ListItemViewModeStoring` with its own key and environment key. Either generalise `DashboardViewSwitch` into a generic `ViewModeSwitch<Mode>` taking icons/labels/ids, or copy it. Existing modes are `detailed, compact, rows`; Gallery differs from Rows. Reset hook must clear the new key in UI-test reset (DSH1-0 section 4 found `LaunchStateResetting` only clears enrollment keys; check whether DSH1 fixed this) |
| Icons | back, menu, add, gift, surprise, check, calm, alert, warn, archived, cart, wallet, person, members, edit, archive, leave, purchases, 3 views, snowflake | `AppIcons` has plus, gift, snowflake, clock, calm, alert, warning, chevron, wallet, budget, enRoute, viewer, coOwner, birthday, 3 dashboard view icons | add `back`, `menu`, `surprise`, `check`, `cart`, `edit`, `archive`, `leave`, `purchases`, gallery; `AppIconsTests` pins the list. Raw `systemImage:` strings in views are banned for provided constants |
| Toast | "Purchase recorded", ~2 s above the tab bar, reversible success only | none | new small component (also needed by later specs); a gap |
| Radii/spacing | card 20, cells 14, tile 13, pill 8, tag 10, 44/64 | `AppRadius`, `AppSize` exist | none |
| Typography | Nunito roles | `AppTextRole` exists | check there is a role for "section label", "stat label", "pill" (DSH1 built them) |
| Sheets | 28 pt top radius, grab bar, content on `bg` | none dedicated (`AppRadius.sheet` exists) | menu sheet, members sheet, record-purchase sheet need presentation styling; use `presentationCornerRadius` with `AppRadius.sheet` |
| Skeletons | header + three groups, busy label, Reduce Motion static | `SkeletonView`/`LoadingView` | add header and group skeletons, honour Reduce Motion (DSH1-0 found the old one does not) |
| Gallery | 2 columns, 1 at large type | none | `LazyVGrid` with `AdaptiveGridItem`, one column at `isAccessibilitySize` |

## 4. Scenario coverage (spec 11)

Mock lane today: `MockFixture` cases `standard`, `allListScenarios`, `budgetNearLimit`, `emptyLists`, plus the dash* set (MockFixture.swift:10-52). Mock lists: owner of child list (`ownerOfChildList`), blind owner of self list, member list, viewer-member list, public non-member list, blind co-owner list, archived list (MockListRepository.swift:501-561), items seeded by `MockItemSeed` with purchases and statuses (MockItemRepository.swift:226+). Missing: items with per-item `quantityPurchasedByMe` (mock seed has purchasers, derive mine until the real field is generated), a list with a limit per scenario (LST-2 near, LST-3 over: reuse `MockBudgetStore.Seed .near/.over`, with list years from the injected clock), a fully bought list (LST-4), a non-blind co-owner list (LST-5; the mock co-owner list is blind), one of every item state including WRAPPED and GIFTED (LST-12), scripted stale (LST-13: `fetchListsScript` exists for lists but not for detail/items), slow load (LST-14), over-budget purchase response (LST-17: `MockPurchaseRecorder` must return `confirmationRequired`), partial purchase (LST-18), a list with items at priorities 1/4/8 (LST-22).

Proposed new `MockFixture` cases (names follow the dash* pattern): `lstShopper`, `lstNear`, `lstOver`, `lstAllBought`, `lstCoOwner`, `lstMember`, `lstRecipient`, `lstViewer`, `lstArchived`, `lstEmpty`, `lstEmptyRecipient`, `lstAllStates`, `lstStale`, `lstSlowLoad`, `lstBuyOverBudget`, `lstPartial`, `lstPriorities`, `lstStress` (one of everything for large text), `lstBlindCoOwner` (D3).

E2E (from `seed-people.md`, to verify on the instance): Hank on G2 (quantity case: Socks AVAILABLE, Mugs PARTIAL 1 of 3, Candles PURCHASED mine 2, Blender AVAILABLE) is the shopper with "Bought by you" and partial; Gina on G2 sees Candles "Already bought" (mine 0) and Mugs partial; Ivan (recipient of G2) is LST-7/LST-21 blind recipient; Dana D and Vera (VIEWER) for LST-8; Mia member of D/F for LST-6 (plus "Add a surprise gift"); Carl on F is the blind co-owner (D3); Paula E public; Nate non-member of E (viewer); Gina on G5 archived (owner of an archived list she is not the recipient of) for LST-9; Hank/Gina G1 `<year>` with limits for LST-2/LST-3 (Ivan's G2 limit 30 spent 45 over). Not seeded: non-blind co-owner (Jane on B is co-owner of the child list B: that is the LST-5 persona), a viewer who is not blind. Year-dependent names (`<year>`), stats year follows the seeding year, so the E2E year rule uses the real clock (DSH1-0 section 4 caveat). A Buy against E2E writes data: use a throwaway user or lane B only (spec LST-16 says so).

Accessibility: `performAccessibilityAudit` exists in the SDK (DSH1-0 section 6); same risks (contrast on gradient, dynamic type launch argument). LST-21 assertion: every blind row's `label`/`value` contains no state words ("Available", "bought", "Surprise", digits for counts); assert a gifting row does carry them so the check is not vacuous.

## 5. Proposed story split (question 10)

One branch (`feat/lst1-list-detail`, current), one commit per story, `scripts/verify.sh` before each report. "Full" = isolated test-writer and implementer, convention-reviewer and acceptance-reviewer, per CLAUDE.md (auth/session..., capability-flag-driven UI, purchase and budget confirmation, generated-client and repository layer). "Solo" = one implementer, convention-reviewer only.

| Story | Content | File scope | Pipeline |
|---|---|---|---|
| LST1-0 | this audit | `Docs/reports/LST1-0-data-feasibility.md` | done |
| LST1-1 | **Prerequisite, human:** re-sync `contract/` and synced Docs to rev 51 (`scripts/sync-contract.sh`); regenerate; review `Docs/ios-catch-up.md` rows (P28 error code, S21 removal of status update, S20 wrapped). Then add `ListItem.quantityPurchasedByMe` (nil for blind), map it, update `MockItemRepository` and seeds. If the human declines the sync: instead add `PurchaseHistoryFilter.listId` and the `listId` query, plus a mine-per-item reader (1.2.3) | Core/Models/ListItem.swift; Features/Items/Repositories/{ItemMapping,GeneratedClientItemRepository,MockItemRepository}.swift; (fallback) Features/PurchaseHistory/Domain/PurchaseHistoryFilter.swift, Repositories/PurchaseHistoryMapping.swift. Sync scripts and `contract/` are human-only | Full (generated-client and repository layer; `@Instrumented` on new async throws repository functions) |
| LST1-2 | Pure audience and menu logic: `ListDetailAudience` (views from flags), plus label, menu rows by flag (Edit, Members, Archive via `canDeleteList`, Leave via `canLeaveList`, Purchases deferred), Members sheet rules (`canSetCoOwner`, note), meta line (id comparison for co-owner), empty-state variants | Core/Models/ListPermissions.swift (extend) or Features/Lists/ViewState/ListDetailAudience.swift; tests under Features/Lists | Full (capability-flag-driven UI) |
| LST1-3 | Pure item logic: grouping, sort (priority, name, id), `ItemPriorityLevel` (map per D8), pill state (mine, partial, wrapped, gifted, surprise) and accessibility labels, blind collapse, open/bought counts | Features/Items/ViewState (new files, supersede ItemListState/ItemRowState); tests | Solo (consumes the audience from LST1-2) |
| LST1-4 | Pure header logic: `ListDetailSentence` rules 1-10 (D2-D4, D7), `ListDetailStatCells` (3 cells, OVER BY, tones), limit/spend lookup from `StatsYear` with year rule, year gate via `DateProviding` | Features/Lists/ViewState (new); Features/Dashboard unchanged | Solo |
| LST1-5 | Tokens and components: stronger metric tint and contrast rows, calm/archived tags, `ItemStatePill`, `PriorityBars`, `ListGroupHeader`, generic view-mode switch plus `ListItemViewMode` and its own store and environment key, new `AppIcons`, toast component, header skeleton, extract Dashboard's private header background and sentence view to shared components | DesignSystem/Colors, DesignSystem/Components, DesignSystem/Icons, Features/Lists/Services (store), Core/Extensions (env key), Features/Dashboard/Components (extraction only); tests incl. `ThemeContrastPairTests`, `AppIconsTests` | Solo |
| LST1-6 | Screen rewrite: `ListDetailView` header, groups, rows (Detailed, Compact, Gallery), Buy buttons (open the sheet from LST1-8 or a stub), stale/empty/archived/loading states, identifiers, removal of old cards and `ListCountsView`/badges, migration of the pinned tests listed in section 2, UITestIdentifiers/ListDetailScreen | Features/Lists/Views (ListDetailView split into header/groups files), Features/Items/Components (ItemRow, ItemsSectionView replaced), ChristmasTrackerUITests pages and identifiers, listed scan tests | Full (capability-flag-driven UI) |
| LST1-7 | Menu sheet and Members sheet: rows by flag, Archive and Leave confirmations, remove co-owner (reuse `ListService.removeCoOwner`), add member (reuse `AddMemberView`), owner-only note, relocate `MembersSectionView` and keep the destructive and dialog scans green | Features/Lists/Views (new ListActionsSheet, MembersSheet; MembersSectionView reshaped), tests (DestructiveRealFiles, DialogActionRealFiles, ButtonChrome retarget, MembersChildrenViewScan) | Full (flags, destructive) |
| LST1-8 | Record purchase quick path: present `RecordPurchaseView` from a Buy button, restyle to spec 8 (stepper, cost field, disclosure, "Enter the total cost"), step two from the server `confirmation_required` (copy: "Check your budget", "Record anyway", "Change the amount"), in-place refresh via `PurchaseRefreshRunner`, "Purchase recorded" toast, keep unconfirmed-purchase path | Features/Purchases/Views, ViewState (copy and form state only), Features/Lists/Views (presenter) | Full (purchase and budget confirmation) |
| LST1-9 | Fixtures and UI tests: new `MockFixture` cases and mock seeds, Mock-lane scenarios LST-1..24, E2E additions (Hank/Gina/Ivan/Dana/Mia/Carl/Jane/Gina G5), identifier table in ui-test-conventions.md, scripted detail-stale and slow-load | App/UITestSupport, ChristmasTrackerUITests (+ E2E), MockListRepository/MockItemRepository/MockPurchaseRecorder, Docs/process/ui-test-conventions.md | Solo |
| LST1-10 | Fix the Add/Edit item priority copy (D8) and any Item detail priority word consistency | Features/Items/Components/ItemFormFields.swift (+ its tests) | Solo |
| LST1-11 (deferred) | "Purchases on this list": `PurchaseHistoryFilter.listId`, filtered Purchases screen, menu row. Needs the design drawn (spec 12.6) | Features/PurchaseHistory | Full (repository layer) |
| End | Package handoff `Docs/handoffs/YYYY-MM-DD-ios-to-brian.md` and report per story | Docs | n/a |

Ordering: 1 (blocks 3 and 6) before 2, 3, 4 (pure, parallel-safe but do them sequentially), 5, 6, 7, 8, 9, 10. File-size note: `ListDetailView` must be split (header, groups, sheets) to stay under 400 lines with function bodies under 40.

## 6. Decisions needed from Brian

| # | Decision | Recommendation |
|---|---|---|
| D1 | Re-sync the contract to revision 51 before LST1-1 (human runs `scripts/sync-contract.sh`; it also regenerates the client and pulls P27, S20, S21, P28)? | Yes. The alternative (GET /purchases by list) is a bigger repository change and an extra request for the same data. |
| D2 | Archived lists: (a) rules 6 and 9 and the limit cell apply to current-year lists only per spec; LST-9/LST-24 say archived shows no limit state. Order rule 7 above 6, or add "not archived" to 6 and 9? (b) Archived recipient/viewer lists never match rule 7: show the Archived chip always? | Exclude archived from 6 and 9; show the Archived chip on every archived list regardless of rule. |
| D3 | Blind co-owner of a self list (Carl on F; `canCreateItem`, `canEditList` true, `canSeeGiftActivity` false, `isRecipient` false): not one of the four views, and rule 3 ("following") is wrong for them. Flat ITEMS list with plus, Edit list, Members; what sentence? | Flat ITEMS list, rule 4/5 style copy ("Add anything for NAME" is wrong: they must not hint at hidden state). Propose: headline "Add items to NAME's list", supporting "NAME can't see what's bought or added as a surprise" is a hint, so use a neutral "Manage this list." Decide copy. |
| D4 | Counting rules: BOUGHT cell vs BOUGHT group (cell counts surprises, group excludes them); BY YOU = distinct items with a purchase by you in purchased/wrapped/gifted (recommended) or units or any purchase; rule 8 test = `purchasedCount == itemCount` (recommended) vs STILL TO BUY empty; rule 10 N and top item include surprises or not. | Use item-level totals from the items array for everything, including surprises; BY YOU only counts fully bought items so it never exceeds BOUGHT. |
| D5 | Archived lists: spec hides plus and Buy; client-guide 6.6/L16 and the flags say a member can still add and buy on an archived list ("Clients add no archived-specific rule"). Follow the spec (client rule) or the flags? Item `canEdit/canDelete` false on archived is an API change not made. | Follow the flags (no client rule) and update the spec, or accept a client rule and record it as a deliberate deviation in DECISIONS. Your call: this is a product rule. |
| D6 | Viewer menu: LST-8 says "no menu actions", but `canLeaveList` is true for viewers and members and section 6 shows Leave. Show Leave for viewers? | Yes, show Leave from `canLeaveList`; change LST-8's wording. |
| D7 | Spec rule 9/6 only mention NAME's limit; the server also warns on the total budget (level `total`). Should the header ignore the total budget (spec) while the purchase panel shows both levels (existing `BudgetWarningPanelState`)? | Yes, header per spec; panel keeps both levels. |
| D8 | Priority map and direction. Spec provisional 1-3 High, 4-7 Medium, 8-10 Low; web 1-3 / 4-6 / 7-10; the iOS add form says "1 = Low". Adopt the web map? Fix the iOS form in this package (LST1-10)? | Adopt the web map, fix the form, ask the API to document direction (row P2). |
| D9 | Over-purchase ("more than k still open"): spec makes it an inline note and allows it; the app asks a confirmation dialog today. | Use the inline note (no dialog, the server allows it). |
| D10 | Members sheet: keep per-member Remove for regular members (exists today, spec draws only the co-owner Remove), and keep the Remove co-owner button in Edit list as well? | Keep both. |
| D11 | "Purchases on this list" menu row: defer until drawn, or build the filter now without design? | Defer (LST1-11). |
| D12 | The list `theme` string has no place in the new header. Drop it from detail, or keep as a line? | Show it as a quiet line under the meta if non-empty, until the design chat decides. |
| D13 | Identifier prefix for the screen root: keep `listDetail.root` (existing UI tests) plus the new `list.*` ids, or migrate everything to `list.*`? | Keep `listDetail.root`, add `list.*`, retire the rest. |

Also for the design chat (not decisions): rule 8's "calm" tone has no token; the Surprise colour token is already present; spec 14 icon `bag`/`cart` choice; "Retry" vs "Try Again" (DSH1-0 raised it for the Dashboard banner; check what DSH1 decided and reuse); the text "the server never says who" in spec 2 should say the list response never names buyers.

## 7. Commands run (read-only)

- `git`/file reads of the repo, `python3` (standard library only) reads of `contract/openapi.json`, `grep`, `find`, `wc`, `diff` of the API repo copies against iOS `Docs/`. No `xcodebuild`, no simulator, no `scripts/sync-contract.sh`, nothing under `contract/` or the synced Docs touched, no network.
- Verified by reading: `contract/STATUS.md` (CONFORMANT, revision 41, synced 2026-11-15T21:29:38Z); `API_rewrite/Docs/DECISIONS.md` header (revision 51, 2026-11-24).

## Deviations

- Spec 02 is "draft v1" and a sibling `Docs/process/ios-ui-testing-proposal.md` is cited as "proposal, not yet approved". It does not exist in `Docs/process/` (only coding-standards, testing-conventions, ui-test-conventions). The lane model used here is `ui-test-conventions.md`.
- Evidence outside the iOS repo (API_rewrite revision 51, web-ui) is used only for the stale-contract finding and the priority question; it is flagged as non-authoritative until synced.

## Not done or partial

- No simulator, build or test run (not allowed in this story). Rev 51 behaviours (P27 field, S20) are read from the backend source and docs, not observed.
- SF Symbol availability of the spec 14 names (`wallet.bifold`, `sparkles`, `rectangle.portrait.and.arrow.right`, `square.grid.2x2`) not checked with `UIImage(systemName:)`.
- The existing Mock repositories' behaviour after a purchase (does `MockPurchaseRecorder` update the mock item status and counts?) was not traced end to end; LST-16 in the Mock lane depends on it.
- Whether `LaunchStateResetting` clears the Dashboard view-mode key (DSH1-0 raised it) was not re-checked; the same question applies to the new item-view key.
- Whether `GET /lists` and `GET /lists/{id}/items` return anything for PUBLIC non-members on the E2E instance (DSH1-0 1.13) is still unverified.
- No `Docs/contract-issues.md` row added (audit story; rows P1-P3 are proposals above). No handoff file (package end only).
