# LST1-9 Gate 1 addendum: fixtures, UI test matrix and screenshot packs (list detail)

Parent: `Docs/reports/LST1-gate1.md`. Solo path (test and fixture work only; no production behaviour changes except mock-lane data and test-only launch support). Spec 02 section 11 (LST-1 to LST-24) and the gaps logged in the LST1-6c, 6b, 7 and 8 reports. Lanes: Mock (no server), Fixture (named scenario in the mock stores). The E2E lane is deferred (see below).

## Coverage matrix (what exists, what this story adds)

| ID | Scenario | Existing runtime coverage | Add in LST1-9 |
|---|---|---|---|
| LST-1 shopper | mixed states, three groups, pills, Buy | `ListDetailBodyUITests.testShopper_labelsAndBuyButtons`, `ListDetailScreenUITests.testOwner_header...` | group order assertion (open, bought, surprises) and the rule 10 sentence |
| LST-2 near limit | warn chip and cell, rule 9 | host scenario only (screenshots) | runtime pin: sentence label "You've used N% of NAME's budget", warn chip words, `list.stat.spent` label |
| LST-3 over | alert chip, OVER BY | `testOverBudget_...` | none |
| LST-4 done | "All bought", no STILL TO BUY, no Buy | host scenario only | runtime pin |
| LST-5 co-owner | meta "Owned by NAME", Members sheet owner-only note | sheets covered; meta line not | `list.meta` label pin |
| LST-6 member | plus "Add a surprise gift", no Edit | menu covered | `list.add` label pin |
| LST-7 recipient | blind flat list | `testRecipient_...` | none |
| LST-8 viewer | flat ITEMS, no plus, Leave only, rule 3 sentence | partial | sentence label pin |
| LST-9 archived | chip, no plus or Buy, no Restore, no limit state | partial | chip word, no limit state on the cell, no Restore row |
| LST-10, LST-11 | empty (can add), empty recipient | host scenarios only | wired runtime tests (new fixtures) |
| LST-12 states | each pill and row style incl. Wrapped and Gifted | shopper labels | assert Wrapped and Gifted words in row labels |
| LST-13 stale | banner and Retry | `testStaleBanner_...` | none |
| LST-14 loading | skeleton with busy label | none | slow-load fixture for list detail, `list.loading` label, then content |
| LST-15 item view | switch, persists, scroll kept | persistence covered | Compact then Gallery, gallery one-column at accessibility size not required; scroll position kept after the switch (assert a mid-list row stays hittable) |
| LST-16, 17, 18 | buy flows | `ListDetailPurchaseUITests` | scroll position kept after recording; total-level warning (scripted); lost-response path (scripted `.unconfirmed`) |
| LST-19 menu by flag | shopper, member, co-owner, viewer | owner, member, viewer | co-owner persona (rows per its flags) |
| LST-20 archive | confirmation names the list, cancel | covered | none |
| LST-21 privacy | recipient and viewer: nothing in the accessibility tree | label scans on rows | full-tree scan: for recipient, viewer and blind co-owner, assert NO element anywhere (any type) whose identifier or label contains purchase state, spend, who bought or surprise text, and no `.buy`, `.pill`, `list.stat.*`, `list.group.surprises` |
| LST-22 priority | priorities 1, 4, 8: High, Medium, Low words, order | none | fixture with priorities 1, 4, 8 and an equal-priority name tie; assert order and words |
| LST-23 large text | accessibility5 light and dark, nothing unreachable | none | runtime test at accessibility5 dark and light (see `DashboardAccessibilityUITests` for the pattern): header buttons, a Buy button, the menu and the item view switch hittable (scroll if needed), plus `performAccessibilityAudit` if the pattern exists in the repo |
| LST-24 older year | past-year list with a limit: no Over budget, no Near limit, spend without a limit | none | fixture with a past-year list and limit; assert the sentence and the spent cell label |

Logged gaps from earlier reports to cover: Try Again from the banner inside the Members sheet after a failed remove; a failed co-owner removal; a failed Archive and a failed Leave banner on the screen; a roster fixture containing the signed-in user (`mock-test`) so "never Remove yourself" and the co-owner `isMe` rule appear in the UI lane; session end tears down open sheets (sign out while a sheet is open: no stale sheet or banner on the next sign-in); 404 item gone through the Buy flow.

## Build

1. Fixtures and mock hooks: add only the fixture cases and scripted failures the new tests need, reusing existing hooks (`failingMemberRemovals`, `purchaseError`, `fetchListDetailScript`, `fetchItemsScript`, `dashSlowLoad`-style delays). Each new `MockFixture` case moves the fixture-count pins in `MockFixtureTests` and `DashboardFixtureLaunchTests`: update them and list each change. Every new fixture gets a contract-style unit test where the existing fixtures have one.
2. UI tests: new classes in the Full plan (names of your choice, for example `ListDetailStatesUITests`, `ListDetailPrivacyUITests`, `ListDetailLargeTextUITests`, `ListDetailFailuresUITests`), page objects extended, identifiers from spec 13. No fixed sleeps; wait on identifiers.
3. Screenshot packs for the category-complete run (written and compiled now, NOT run in this story): `ListDetailSheetsScreenshotPackUITests` (List actions sheet per persona, archive and leave confirmation sheets, Members sheet as owner and as co-owner, Edit list sheet) and `ListDetailPurchaseScreenshotPackUITests` (Buy sheet empty, typed cost, over-purchase note, budget-check step, in-flight confirm, error banner, the toast), plus `ListDetailStatesScreenshotPackUITests` (loading skeleton, stale banner, items unavailable, archived). Each captures light, dark, accessibility5 light and dark, several shots per mode like the existing packs; add them to `Screenshots.xctestplan` (skipped in `Full.xctestplan`) and document them in `ui-test-conventions.md`. Verify they COMPILE (`scripts/build.sh` for the UI test target through the normal test build); do not run the Screenshots plan.
4. Docs: a matrix table in `Docs/process/ui-test-conventions.md` mapping LST-1 to LST-24 and the logged gaps to the test names, and the new fixtures table rows.
5. E2E (spec LST-1, 7, 8, 16 lane B, personas Hank, Gina, Ivan, Dana, Mia, Carl, Jane): deferred, not written here, because the E2E tests skip without the local instance and registration code and cannot be verified from this environment. Log it as backlog B-8 with the persona map from the LST1-0 audit.

## Rules

Same UI-test rules as before (`AGENTS.md`): `--only` per class, Smoke, default workers, the Dashboard or Full plan at most once at hand-back, NEVER the Screenshots plan. Known red: `DashboardDensityUITests/testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity`, `DashboardStateUITests/testDSH11_loading_skeletonThenContent`; known intermittent: the Save Password first-tap failure (B-5, B-5b), `DashboardStateUITests/testDSH10_...` and `DashboardAccessibilityUITests/testDSH14_...` (B-7). No background polling loops. No `cd`. Report wall times.
