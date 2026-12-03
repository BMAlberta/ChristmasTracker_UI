# iOS backlog

Items deliberately deferred. Each row says why and what unblocks it.

| ID | Item | Why deferred | Unblocks it | Raised |
|---|---|---|---|---|
| B-1 | API should refuse plus (add item) and Buy (record purchase) on archived lists, and return item `canEdit`/`canDelete` false there | Client-guide 6.6 / L16 says clients add no archived-specific rule, and the server flags still allow both. LST1 hides plus and Buy on archived lists in the client (deliberate deviation from L16) | Backend change (contract change); then the client rule can be removed and the flags followed | LST1, 2026-12-01 |
| B-2 | "Purchases on this list" menu row (spec 02 section 6) | Not drawn in the prototype; `PurchaseHistoryFilter` has no `listId`, so it needs a repository change | Design chat draws it; then LST1-11 | LST1, 2026-12-01 |
| B-4 | `DashboardStateUITests/testDSH11_loading_skeletonThenContent` is timing-fragile: the `dashSlowLoad` fixture holds the request for a fixed few seconds and the test looks for `dashboard.loading` only after the login steps. It failed in three Full or Dashboard runs on `feat/lst1-list-detail` and passed in others ("No matches found for dashboard.loading"). Not baselined on `main` | Nothing in LST1 touches the Dashboard loading path; not in scope | Baseline on `main`, then lengthen the fixture hold or hold the request until the test releases it | LST1-6b, 2026-12-02 |
| B-3 | Revisit the product rule for a blind co-owner of someone else's self list (seed: Carl on Fiona's list F) | An odd case: not one of the spec's four views. LST1 gives it a neutral flat ITEMS view with plus, Edit list and Members | Product review | LST1, 2026-12-01 |
