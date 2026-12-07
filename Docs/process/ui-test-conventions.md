# UI test conventions

UI tests live in `ChristmasTracker/ChristmasTrackerUITests/`. They are XCTest, run only through the
test plans below, and are not part of `scripts/test.sh` or `scripts/verify.sh` (decision for the
human: add Smoke to verify.sh later).

## Identifiers

- Format `<screen>.<element>`, lower camel case, for example `login.emailField`, `dashboard.root`.
- Written as a string literal in the view. Never built from display text, never with string
  interpolation or `+`.
- A data id is appended only through `AccessibilityID.make("dashboard.card", id: entry.id)`, which
  gives `dashboard.card.<id>`. The base must be a plain literal. The view scan tests enforce this.
- Every identifier a UI test uses is declared once in `UITestIdentifiers.swift`.

## Page helpers

One struct per screen in `Pages/` (`LoginScreen`, `DashboardHomeScreen`). It holds the `XCUIApplication`,
exposes elements as computed properties found by identifier
(`app.descendants(matching: .any)[UITestIdentifiers...]`), and exposes actions (`signIn`) and
`waitUntilVisible()`. Tests call helpers; they do not query the app directly.

## Launch arguments

`UITestLaunch.launchApp(fixture:dynamicType:appearance:)` always passes
`-apiModeOverride mock -uiTestAnimationsOff -uiTestResetState`. All flags are ignored in a
production environment.

| Argument | Meaning |
| --- | --- |
| `-apiModeOverride mock` | Mock mode, no server (existing flag). |
| `-uiTestAnimationsOff` | Animations disabled. Reduce Motion is recorded in `UITestLaunchOptions.reduceMotion` only; the system setting is read by `SkeletonView` (static under Reduce Motion). |
| `-uiTestResetState` | Before anything is built: clear the Keychain, enrollment-history UserDefaults and the network cache. See the warning below. |
| `-uiTestDynamicType <size>` | One of xSmall, small, medium, large, xLarge, xxLarge, xxxLarge, accessibility1 to accessibility5. |
| `-uiTestAppearance <light or dark>` | Forces the color scheme. |
| `-uiTestDashboardDensity <detailed or compact or rows>` | Sets the dashboard's saved list view mode at launch (the same store the view switch writes), so a test needs no tap on the view switch. Ignored in production; a bad value is rejected like the other flags. |
| `-mockFixture <name>` | Selects the mock data set (below). |
| `-mockVersionState <state>` | Update screens (existing flag). |
| `-uiTestBaseURL <url>` | E2E lane. Real-mode API base URL: host only, `http(s)://host[:port]` (a trailing slash is dropped). A path, query, fragment, user info, empty host or missing scheme is rejected like the other bad values; the fail-fast message reports it as `-uiTestBaseURL=<invalid>` and never echoes the value (it may contain credentials). Used with `-apiModeOverride real`; the client appends `/tracker/v2` itself (contract rule C10). Ignored in production; Debug's default `http://localhost:3010` is untouched. |

### Bad values stop the app

An unknown or missing value for `-uiTestDynamicType`, `-uiTestAppearance` or `-mockFixture` is
collected in `UITestLaunchOptions.rejectedArguments` (`<flag>=<value>`, or `<flag>=<missing>` when the
value is absent or the next token starts with `-`). In a non-production environment the app then
stops at launch with `Invalid UI test launch arguments: ...`, so a typo can never silently run the
wrong fixture. Valid parts are still applied by the parser. Production returns `.none`, so this can
never trigger there.

### `-uiTestResetState` warning

It wipes ALL generic and internet Keychain passwords and the enrollment-history defaults of the build
it launches in. Launching a developer build by hand with it logs that build out. The gate is "not
production", not "mock mode".

## Fixtures

| Fixture | Data |
| --- | --- |
| `standard` | Three default lists, default items, budget Tommy 150.50 of 600, Jordan 79.99 of 300. |
| `allListScenarios` | Seven lists: adds viewer, public and archived lists. |
| `budgetNearLimit` | Standard lists; Tommy at 93 percent of limit, Jordan over it. |
| `emptyLists` | No lists, no items. |
| `listMembers` | LST1-7: every list scenario (as `allListScenarios`) plus `mock-list-shared` ("Riley's Shared List": you own it, co-owner Pat Sample, members Casey Member and Jordan Sample). The FIRST member Remove throws `ListError.server`, later ones answer; removing the co-owner is not counted. |
| `purchaseError` | LST1-8: the standard lists; the FIRST record-purchase call throws `PurchaseError.server` (the quick sheet shows `buy.banner`), the next answers. |
| `listScenarios` | LST1-9: the standard lists plus ten extra current-year lists you own (item mock and purchase access know their items): `mock-list-empty` (empty, can add), `mock-list-empty-self` (empty, you are the recipient), `mock-list-allbought` (everything bought), `mock-list-priority` (priorities 1, 4, 4, 8 with the name tie Amber Mug before Blue Mug), `mock-list-states` (open, partly bought 1 of 3, bought by you, bought by someone else, wrapped, gifted), `mock-list-long` (14 open items, equal priority, for the scroll tests), `mock-list-roomy` (the recipient's mock limit is 1000, the total limit 50: a purchase over 50 gets a total-level warning ALONE), `mock-list-paths` (`mock-item-lost-1`: the first record call RECORDS the purchase and then throws `PurchaseError.unconfirmed`; `mock-item-ghost-1`: shown by the item mock but unknown to the purchase access, so recording answers 404), `mock-list-roster` (you own it; roster Casey Member and "Test User" = the signed-in `mock-test`; co-owner Pat Sample) and `mock-list-roster-co` (contrived: you are the CO-OWNER, so the meta line reads "Owned by Pat Sample", and the flags would show Remove on your own row). |
| `listOlderYear` | LST1-9: the standard lists plus `mock-list-child-older` ("Tommy's Last Year", the year before, one open and one bought item) and a budget for that year: total 600, Tommy limit 200 (spent 300), Jordan limit 100 (spent 120). |
| `listActionErrors` | LST1-9: as `listMembers`, and the FIRST co-owner removal and the FIRST Archive (`deleteList`) also throw `ListError.server`. The first member removal (also the first Leave) throws as in `listMembers`. Later calls answer. |

Mock purchases (LST1-8): a recorded mock purchase moves the mock item (purchased total, status PARTIAL or PURCHASED, the caller's own
count), so the list rows, the stat cells and the groups change after a record. The mock recorder asks for the budget confirmation when a
purchase would take the recipient's or the total spend above 50 (`MockPurchaseRules`); a lower amount records at once.

## Lanes

| Lane | App mode | Server | Plan | In verify.sh |
| --- | --- | --- | --- | --- |
| Mock | `-apiModeOverride mock` + fixture | none | Smoke, Full | Smoke only |
| Fixture | reserved (recorded responses) | none | none | no |
| E2E | `-apiModeOverride real -uiTestBaseURL <url>` | local E2E instance, default `http://localhost:3011` | E2E | never (needs the instance) |

## E2E lane

Tests in `ChristmasTrackerUITests/E2E/` drive the real app against the real API. Plan `E2E.xctestplan`
selects `E2EReadOnlyViewerTests` and `E2EWriteListTests`; `Full` also contains them, and they skip
(never fail) when the instance is unreachable or the code is missing.

Environment (exported by the human, forwarded by `scripts/ui-test.sh E2E` as `TEST_RUNNER_*`):

- `E2E_BASE_URL`: default `http://localhost:3011`.
- `E2E_REGISTRATION_CODE`: needed only by the write lane. It lives in `API_rewrite/.env.e2e`, outside
  this repo; the human exports it in their shell. Never commit it, log it or put it in a report.

Status: the write lane is verified (5 of 5 runs on 2026-11-28, with the code supplied by the person
running). Without the code the read-only test passes and the write test skips with exit 0; the skip
message ("E2E_REGISTRATION_CODE is not set; skipping the E2E test that registers a user") appears only
in the xcresult, not in the console summary or result file. Run it as
`E2E_REGISTRATION_CODE=<code> scripts/ui-test.sh E2E`; the code comes from the human.

Failure signature `Test crashed with signal kill` (or `Runner encountered an error`): check for a
concurrent run (see Never run two test runs at once). A register 403 with server code 1017 means the
code is wrong for this instance (the dev instance has a different one).

Start the instance (human): `API_rewrite/scripts/e2e-up.sh up [--fresh]`, then `status`, later `down`.

Rules:

- Seed personas are read-only: log in, read, assert; never change them. Their password is in
  `API_rewrite/Docs/local-development.md` section 7.
- Write tests always register a throwaway user (unique email per run) and only touch its data.
- Contract rule: if the server disagrees with the contract or docs, do not work around it. Add a row to
  `Docs/contract-issues.md` (client "ios") and stop that item.
- Do not test 429 here. The E2E instance limits are 100000, so it cannot occur.
- `scripts/ui-test.sh E2E` exits 3 without building when `GET /livez` fails, records the API commit
  (from `/tracker/v2/health`), the base URL and whether a code was provided (yes or no, never the code),
  and exits 3 with `E2E: all tests skipped` when nothing executed.

E2E identifiers (declared in `UITestIdentifiers.swift`):

| Identifier | Where |
| --- | --- |
| `dashboard.root` | the dashboard scroll view |
| `dashboard.header` | the header container (pill, plus button, greeting, sentence, cells) |
| `dashboard.pill` or `dashboard.pillSoon` | the countdown pill; label is the full phrase. `dashboard.pillSoon` is the emphasized (gold) pill at 7 days or fewer and on Christmas Day |
| `dashboard.new` | the 44pt plus button, label "Create list"; opens the Create list form |
| `dashboard.sentence` | the state sentence, one element (headline, supporting line, tone chip words) |
| `dashboard.statBought`, `dashboard.statSpent`, `dashboard.statBudget` | the three stat cells, one element each (label, value, sub line) |
| `dashboard.bannerStale`, `dashboard.bannerRetry` | the stale banner message ("Couldn't update. Showing saved data.") and its Retry button |
| `dashboard.updatedNote` | "Updated just now", after a refresh that recovered from the stale banner |
| `dashboard.loading` | the loading skeleton of the header, one busy element with a label |
| `dashboard.emptyCreate` | "Create a list" button of the empty state |
| `dashboard.error` | the full error of a first load with nothing to show (Try Again) |
| `dashboard.sectionShopping`, `dashboard.sectionDone`, `dashboard.sectionOwn`, `dashboard.sectionFollowing` | section labels, above their cards |
| `dashboard.viewSwitchDetailed`, `dashboard.viewSwitchCompact`, `dashboard.viewSwitchRows` | the list view switch in the SHOPPING FOR header (icon-only buttons, 44pt, labels "Detailed cards", "Compact cards", "Rows"); the chosen one has the selected trait. Absent when there is no SHOPPING FOR section |
| `dashboard.card.<id>` | one Detailed or Compact card, ONE element: label "NAME. TITLE."; value with the numbers for lists you can buy on only (own and following have no value) |
| `dashboard.row.<id>` | one row of the Rows density, ONE element with the same label and value as the card |
| `dashboard.tag.<id>` | the entry's tag (any density), its own element beside the card or row, never inside it; label is its words |
| `dashboard.archived` | the "Archived lists (n)" link row, only when archived lists exist |
| `archived.root` | the archived lists screen (Rows style: one grouped card of rows) |
| `archived.row.<id>` | one archived list, ONE element: label "NAME. TITLE.", no value, no tag, at least 64pt high; rows touch (1pt divider) |
| `listDetail.root` | list detail scroll content, once loaded (kept in LST1-6c, D13) |
| `list.header`, `list.back`, `list.menu`, `list.add`, `list.sentence` | the wired list detail (LST1-6c, spec 02 section 13): header, back (44pt, "Back to Lists"; also shown over the loading skeleton and the full error), the actions menu (only when the flags give it rows), plus ("Add item" or "Add a surprise gift"), the state sentence (one element, chip words included) |
| `list.stat.bought`, `list.stat.byYou`, `list.stat.spent` | the stat cells, sighted views only (one element each; none for recipient, contributor or viewer) |
| `list.group.<open|bought|surprises|items>` | a group section header (a heading) |
| `list.item.<id>` | one item row or gallery card, ONE element whose label carries the state words (sighted only); `list.item.<id>.buy` is the separate Buy button, only for open or partly bought items on a list you can buy on |
| `list.itemView.detailed|compact|gallery` | the item view switch on the first group header; the chosen one has the selected trait. Stored under its own key, separate from the Dashboard's |
| `list.banner.stale`, `list.banner.retry` | the stale banner ("Couldn't update. Showing saved data.") and its Retry button, in the banner slot of the body |
| `menu.edit`, `menu.members`, `menu.archive`, `menu.leave` | the List actions sheet (LST1-7, `ListActionsSheet`; title "List actions"); only the rows `ListDetailActions.menuRows` gives, each a button. Archive list and Leave list are plain cranberry text rows |
| `menu.archive.title`, `.message`, `.confirm`, `.cancel`; `menu.leave.title`, `.message`, `.confirm`, `.cancel` | the destructive confirmation SHEET (LST1-7, `DestructiveConfirmationSheet`, handed over from the actions sheet in the same sheet slot): title and message texts, the cranberry-filled confirm button ("Archive list", "Leave list") and a plain Cancel |
| `members.row.<personId>`, `members.remove`, `members.add`, `members.close`, `members.ownerNote`, `members.actionBanner` | the Members sheet (LST1-7, `ListMembersSheet`): one element group per person (the owner, the co-owner, then the roster), the Remove buttons (label "Remove NAME" or "Remove NAME as co-owner"; only where the flags give one), "Add a member" (primary), Close, the owner-only note and the action banner of a failed remove, inside the open sheet. There is no Leave in this sheet |

| `buy.sheet`, `buy.quantity`, `buy.cost`, `buy.more`, `buy.submit`, `buy.cancel`, `buy.note`, `buy.banner`, `buy.store`, `buy.confirmation`, `buy.tracking`, `buy.notes` | the quick record-purchase sheet of the list screen (LST1-8, `RecordPurchaseQuickSheet`; Item detail and Add item keep the old form): the content container, the quantity stepper (SwiftUI splits its identifier: the buttons are `buy.quantity-Increment` and `buy.quantity-Decrement`, each with the quantity as its accessibility value), the total cost field, the "Store, order number and notes" disclosure and its four fields, the primary button (label "Enter the total cost" while disabled, "Record purchase" when ready), Cancel, the inline over-purchase note, and the standard error banner (inside the sheet, never a toast) |
| `buy.warn.title`, `buy.warn.block`, `buy.warn.confirm`, `buy.warn.change` | the sheet's second state, shown only when the server answers `confirmation_required`: "Check your budget", one alert panel per warning, "Record anyway" (the quick sheet's cranberry fill, a named exception) and "Change the amount" |
| `toast` | the toast of the list screen; "Purchase recorded" after a recorded purchase (label is the message) |

Retired in LST1-6c (the old list detail screen; the page object `ListDetailScreen` exposes `retiredElements`, which must stay
empty): `listDetail.itemStatus` (now the state words in the `list.item.<id>` label; the pill is not queryable), `listDetail.purchaseCount`
(now `list.stat.*`), `listDetail.editButton` (now `menu.edit`), `listDetail.archiveButton` (now `menu.archive`),
`listDetail.addItemButton` (now `list.add` and `list.empty.add`) and `listDetail.itemsUnavailable` (now `list.itemsUnavailable`, the card
shown when the items failed to load and nothing is cached: header title and meta, no sentence, no cells, no empty card).
Also retired in LST1-7 (with `MembersSectionView`): `listDetail.leaveButton` (Leave is only `menu.leave`, then the confirmation sheet),
`listDetail.addMemberButton` (now `members.add`) and `listDetail.removeMemberButton` (now `members.remove`). The members sheet repeats the
screen's action banner (`members.actionBanner`) so a failed remove is visible while the sheet is open.

`ListDetailSheetsUITests` (LST1-7, in `Full`, not pixel based; run it with `--only ListDetailSheetsUITests`) covers the actions sheet rows per
persona, the archive and leave confirmation sheets (title, message, Cancel, Confirm) and the members sheet (Remove on the co-owner row, the
owner-only note, Close, remove co-owner end to end, a failed remove inside the open sheet). It uses the `standard` and `allListScenarios`
fixtures and the `listMembers` fixture: every list scenario plus `mock-list-shared` (an owner list with a co-owner, Pat Sample, and members
Casey Member and Jordan Sample) whose FIRST member Remove throws `ListError.server` (`MockListRepository.failingMemberRemovals`); removing
the co-owner is not counted.

Known flaky: `ListDetailSheetsUITests/testActions_archivedListHasNoArchiveRow` passes at `--workers 1` but can fail at the default
worker count with "the archived lists screen did not open" (the system "Save Password?" sheet swallows the tap; backlog B-5, the same
family as `ArchivedListsUITests`). Re-run it alone with `--only` and `--workers 1`; do not add dismissal tricks. Cancel on a confirmation
sheet closes the whole sheet (it does not return to the actions sheet): a ruling, pinned by the tests.

## List detail test matrix (LST1-9)

Spec 02 section 11 mapped to the tests that pin it. All of them are mock-lane classes in `Full`, not pixel based; run one with
`scripts/ui-test.sh Full --only <Class>`. The base class `ListDetailUITestCase` (no tests) opens a list from the Dashboard
with a fixture; the page objects are `ListDetailScreen` and `BuySheetScreen`. The E2E additions are deferred (backlog B-8).

| ID | Test (class / test) | Fixture |
|---|---|---|
| LST-1 shopper | `ListDetailBodyUITests/testShopper_labelsAndBuyButtons`; `ListDetailScreenUITests/testOwner_header...`; `ListDetailStatesUITests/testLST1_shopper_groupsInOrderAndTheRule10SentenceNamesTheTopOpenItem` | `standard` |
| LST-2 near limit | `ListDetailStatesUITests/testLST2_nearLimit_sentenceChipAndSpentCellWarn` | `budgetNearLimit` |
| LST-3 over | `ListDetailBodyUITests/testOverBudget_...` (host); `ListDetailStatesUITests/testLST3_over_sentenceChipAndOverByCellOnTheWiredScreen` | `dashOver` |
| LST-4 done | `ListDetailStatesUITests/testLST4_done_allBoughtChipNoOpenGroupNoBuy` | `listScenarios` |
| LST-5 co-owner | `ListDetailStatesUITests/testLST5_coOwner_metaLineSaysOwnedByTheOwner` (meta); `ListDetailSheetsUITests/testMembers_coOwnerSeesTheOwnerOnlyNoteAndNoCoOwnerRemove` (sheet) | `listScenarios`, `allListScenarios` |
| LST-6 member | `ListDetailStatesUITests/testLST6_member_plusSaysAddASurpriseGift`; `ListDetailScreenUITests/testMenu_memberOffersMembersAndLeaveOnly` | `standard` |
| LST-7 recipient | `ListDetailBodyUITests/testRecipient_...` (host); `ListDetailScreenUITests/testRecipient_noBuyNoCellsNoStateWords` | `standard` |
| LST-8 viewer | `ListDetailStatesUITests/testLST8_viewer_followingSentenceFlatItemsNoPlus`; `ListDetailSheetsUITests/testActions_viewerSeesLeaveOnly` | `allListScenarios` |
| LST-9 archived | `ListDetailStatesUITests/testLST9_archived_chipNoPlusNoBuyNoLimitStateNoRestore` | `dashArchivedOnly` |
| LST-10 empty | `ListDetailStatesUITests/testLST10_emptyCanAdd_cardAndAddTheFirstItem` | `listScenarios` |
| LST-11 empty recipient | `ListDetailStatesUITests/testLST11_emptyRecipient_startYourListSentenceAndCard` | `listScenarios` |
| LST-12 states | `ListDetailStatesUITests/testLST12_everyStateHasItsWordsAndTheBuyButtonsFollowThem` | `listScenarios` |
| LST-13 stale | `ListDetailScreenUITests/testStaleBanner_failedRefreshShowsItAndRetryClearsIt` | `dashStale` |
| LST-14 loading | `ListDetailStatesUITests/testLST14_loading_skeletonWithABusyLabelThenContent` | `dashSlowLoad` |
| LST-15 item view | `ListDetailScreenUITests/testItemView_persistsAcrossRelaunch...`; `ListDetailItemViewUITests/testItemView_compactThenGalleryKeepEveryRowAndTheScrollPosition` | `standard`, `listScenarios` |
| LST-16 buy | `ListDetailPurchaseUITests` (sheet, disabled title, record, toast); `ListDetailPurchasePathsUITests/testRecord_keepsTheScrollPosition` | `standard`, `listScenarios` |
| LST-17 buy over budget | `ListDetailPurchaseUITests/testOverBudget_...`; `ListDetailPurchasePathsUITests/testTotalLevelWarning_oneTotalPanelAndNoRecipientPanel` | `standard`, `listScenarios` |
| LST-18 buy partial | `ListDetailPurchaseUITests/testRecord_partialQuantityKeepsTheBuyButtonAndTheGroup`; `ListDetailPurchasePathsUITests/testLostResponse_*` (the lost-response path) | `standard`, `listScenarios` |
| LST-19 menu by flag | `ListDetailSheetsUITests/testActions_*` (owner, member, viewer); `ListDetailPersonasUITests/testLST19_coOwner_menuRowsFollowItsFlagsEditMembersArchiveNoLeave` | `standard`, `allListScenarios` |
| LST-20 archive | `ListDetailSheetsUITests/testArchive_confirmationNamesTheList...` | `standard` |
| LST-21 privacy | `ListDetailPrivacyUITests/testLST21_recipient_*`, `_viewer_*`, `_blindCoOwner_*` (full-tree scan of every element for state, spend, who bought and surprise words and for `.buy`, `.pill`, `list.stat.*`, sighted groups) plus `_positiveControl_*` | `standard`, `allListScenarios` |
| LST-22 priority | `ListDetailStatesUITests/testLST22_priority_wordsAndOrderHighFirstThenByName` | `listScenarios` |
| LST-23 large text | `ListDetailLargeTextUITests/testLST23_largeText_accessibility5{Light,Dark}{HeaderCellsAndMenuHold,SwitchesAndBuyAreReachable,PassesTheAudit}` | `standard` |
| LST-24 older year | `ListDetailStatesUITests/testLST24_olderYear_noLimitStateAndTheSpendWithoutALimit` | `listOlderYear` |

Gaps logged by LST1-6c, 6b, 7 and 8:

| Gap | Test |
|---|---|
| Try Again from the banner inside the open Members sheet | `ListDetailFailuresUITests/testMembers_tryAgainInTheSheetBannerRetriesTheFailedRemove` |
| Failed co-owner removal | `ListDetailFailuresUITests/testMembers_failedCoOwnerRemovalKeepsTheRowShowsTheBannerAndTryAgainRemoves` |
| Failed Archive, failed Leave (banner on the screen, Try Again finishes) | `ListDetailFailuresUITests/testArchive_failedShowsTheBannerOnTheScreenAndTryAgainArchives`, `testLeave_failedShowsTheBannerOnTheScreenAndTryAgainLeaves` |
| Roster with the signed-in user (never Remove yourself; the co-owner isMe rule) | `ListDetailPersonasUITests/testMembers_rosterWithTheSignedInUserNeverOffersRemoveOnThem`, `testMembers_coOwnerRowOfTheSignedInUserHasNoRemoveEvenWhenTheFlagsWouldShowOne` |
| Session end tears down open sheets | NOT covered: nothing in the mock lane can end the session while a sheet is open (sign-out is on the Profile tab, which a sheet covers, and no mock hook ends a session). Needs a test-only launch hook (a scope decision); unit coverage is `resetMembersState` in the wiring scans |
| Lost-response purchase path | `ListDetailPurchasePathsUITests/testLostResponse_*` |
| Total-level warning | `ListDetailPurchasePathsUITests/testTotalLevelWarning_oneTotalPanelAndNoRecipientPanel` |
| 404 item gone | `ListDetailPurchasePathsUITests/testItemGone_aNotFoundClosesTheSheetWithoutAToastOrABanner` (the mock does not remove the item: only the silent close is asserted) |
| Scroll position kept after recording | `ListDetailPurchasePathsUITests/testRecord_keepsTheScrollPosition` |
| Try Again after a server error in the purchase sheet | `ListDetailPurchasePathsUITests/testError_tryAgainInTheSheetBannerRecordsThePurchase` |

Known behaviour of these classes (LST1-9 runs): the FIRST test that opens a list on each simulator clone failed with "the list
detail screen did not appear" in every run (the B-5 Save Password family: at 3 workers each of the three clones lost its first
test, at 1 worker the first test lost it); the same test passes when another test runs before it on that clone (re-run it
together with any earlier test, for example `--only ArchivedListsUITests/testArchived_rowsAreOneElementEachWithNameAndTitleAndNoValue
--only <your test> --workers 1`). No dismissal trick is kept in the tests. `scrollIntoView` (in `ListDetailUITestCase`) waits until
the Dashboard has stopped scrolling before it taps an entry: with the 13 lists of `listScenarios` a tap on a still-moving
scroll view only stops it. Harness notes: (1) the `-uiTestDynamicType` override is a SwiftUI `.dynamicTypeSize` on the root view and did NOT
reach presented sheets (the List actions title was 29pt tall at accessibility5, rows 42.25pt). The list detail classes and the
three packs therefore ask for accessibility5 the system way, launch argument `-UIPreferredContentSizeCategoryName
UICTContentSizeCategoryAccessibilityXXXL` (`UITestLaunch.arguments(systemContentSize:)`, mapped in
`ListDetailUITestCase.launchWithSystemSize`); `ListDetailLargeTextUITests` asserts that the sheet text is large and that the
rows are at least 44pt and not clipped. The Dashboard classes keep the root override. (2) the item view Gallery is a lazy grid,
so only the cards near the screen exist.

Screenshot packs of the real screen (written in LST1-9, NOT run there; in `Screenshots`, skipped in `Full`; a unit scan,
`ListDetailViewsSourceScanTests/everyPackIsPinnedToTheScreenshotsPlan`, pins every `*ScreenshotPackUITests` class to that):
`ListDetailSheetsScreenshotPackUITests` (actions sheet for owner, member, viewer and co-owner, archive and leave
confirmations, Members sheet as owner and co-owner, Edit list), `ListDetailPurchaseScreenshotPackUITests` (sheet empty,
typed cost, over-purchase note, budget check, confirm in flight (best effort: the mock answers at once), error banner, toast)
and `ListDetailStatesScreenshotPackUITests` (loading skeleton, stale banner, items unavailable, archived). Each test is one
scenario launched in four modes (light, dark, accessibility5, accessibility5-dark) with a shot at the top and after each
swipe up (at most 6) until two shots are identical. Names `<pack>-<scenario>-<mode>-<nn>` with pack `listDetailSheets`,
`listDetailPurchase` or `listDetailStates`; the shared base class is `ListDetailScreenshotPackCase`.

## Rules

- No fixed sleeps. Wait with `waitForExistence(timeout:)` or an expectation on an element.
- Never add a retry to make a test pass; fix the cause.
- Flake check: before merging a UI test change, `scripts/ui-test.sh Smoke --repeat 5` (or the plan
  you changed) must be green five times in a row.

## Running

```
scripts/ui-test.sh Smoke
scripts/ui-test.sh Full
scripts/ui-test.sh Smoke --repeat 5
scripts/ui-test.sh E2E
scripts/ui-test.sh Dashboard
scripts/ui-test.sh Screenshots
```

Screenshot matrix (ui-test-speed-b S2c): every pack runs light only by default (the dashboard pack: Detailed, Compact,
Rows in light; the list detail packs and the full-error pack: light). `CT_SCREENSHOT_MATRIX=full` adds dark, accessibility5
and accessibility5-dark (the dashboard pack: dark and accessibility5 in all three densities); in the component gallery
pack the three non-light tests skip without it. POLISH2-2 (R1, R6): the dashboard packs add one scrolled frame per
accessibility5 density, `<fixture>-accessibility5-<detailed|compact|rows>-lower` (all four dashboard pack classes share
the base class); the `typedCost` scenario of the Purchase pack has three frames per mode (01 "abc" with its error, 02
"1000000" with its error, 03 a valid amount; at accessibility5 the button label of 01 and 02 sits under the keyboard).
`scripts/ui-test.sh` forwards the variable to the test runner as
`TEST_RUNNER_CT_SCREENSHOT_MATRIX` (xcodebuild only passes `TEST_RUNNER_`-prefixed variables, with the prefix stripped);
the tests read `ScreenshotMatrix.isFull` (`UITestLaunch.swift`). The counts and mode lists below describe the full matrix.

`Dashboard.xctestplan` runs every Dashboard class (header, sections, states, accessibility, densities, scroll,
stat cells, archived, E2E personas). `Screenshots.xctestplan` runs seventeen classes, the screenshot packs for design review (they assert no pixels, and `Full`
skips all seventeen; `Dashboard` includes none of them): the four dashboard packs `DashboardScreenshotPackUITests`,
`DashboardNearScreenshotPackUITests`, `DashboardOverScreenshotPackUITests` and `DashboardAllBoughtScreenshotPackUITests`,
`FullErrorScreenshotPackUITests`, `ListDetailComponentsScreenshotPackUITests`, the four body packs
`ListDetailBodyScreenshotPackUITests` and `ListDetailBody2` to `ListDetailBody4ScreenshotPackUITests` (S1 split), and (LST1-9)
`ListDetailSheetsScreenshotPackUITests`, `ListDetailPurchaseScreenshotPackUITests` and `ListDetailStatesScreenshotPackUITests`,
and (FRM1-6) the four form packs `CreateListScreenshotPackUITests` (ln1 to ln4), `EditListScreenshotPackUITests` (le1 to le3),
`AddItemScreenshotPackUITests` (in1 to in6) and `EditItemScreenshotPackUITests` (ie1, ie2), on the base `FormsScreenshotPackCase`.
Names `<createList|editList|addItem|editItem>-<scenario>-<mode>-<nn>`; a frame with the keyboard up ends `-kb`.
It attaches 43
named images from the first two packs: 37 from the dashboard pack
(`<fixture>-<light|dark|accessibility5>-<detailed|compact|rows>`) and 6 from the full-error pack
(`fullError-<dashboard|children>-<light|dark|accessibility5>`); plus the component gallery shots (below). Export them
from the xcresult bundle path the script prints, into a NEW EMPTY folder outside the repo (never reuse one), and do
not commit them: `xcrun xcresulttool export attachments --path <bundle> --output-path <new empty folder>`.

`ListDetailComponentsScreenshotPackUITests` (LST1-5d) shows the list detail components (stat cells, tags, header
sentences, pills, priority, group headers, view switches, skeleton, gallery grid, toast) in a UI-test-only gallery,
`ListDetailComponentGallery`, reached with the launch argument `-uiTestComponentGallery` (ignored in production, like
the other launch flags). It launches without a fixture or sign-in, scrolls the one screen until the marker
`gallery.end` is on screen, and attaches a shot at the top and after each swipe, in four modes: light, dark,
accessibility5 and accessibility5 dark. The toast shows only while the last section is on screen (so it never covers
another component); the pack ends with one extra shot named `...-<nn>-toast`. Names:
`listDetailGallery-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
Identifiers: `gallery.root`, `gallery.end`, `gallery.section.<title>`.

`ListDetailBodyScreenshotPackUITests` (LST1-6b) shows the real list detail body (`ListDetailBody`: header, item rows,
gallery cards, groups, empty card) built from the real content model with fixture data, no network and no sign-in.
The app's UI-test-only host `ListDetailBodyScenarioHost` is reached with `-uiTestListDetailBody <scenario>` (ignored
in production, like the other flags; an unknown or missing scenario stops the app at launch like a bad fixture). It
is checked after the configuration-error branch in `ChristmasTrackerApp`. The item view is local to the host (no
stored setting). Scenarios: `shopper`, `shopperCompact`, `shopperGallery`, `nearLimit`, `overBudget`, `allBought`,
`coOwner`, `member`, `recipient`, `viewer`, `blindCoOwner`, `archived`, `emptyCanAdd`, `emptyRecipient`,
`emptyCannotAdd`, `stress` and `stressGallery` (long words, for the largest text size). One test per scenario; each
launches the app in four modes (light, dark, accessibility5, accessibility5-dark), takes a shot at the top and after
each swipe up until two shots in a row are identical (at most 14 swipes). The class is in `Screenshots` and skipped in
`Full`. Names: `listDetailBody-<scenario>-<light|dark|accessibility5|accessibility5-dark>-<nn>`. Identifiers on the
host: `listDetail.root` plus the spec 02 section 13 `list.*` identifiers. The host is a test aid for 6b; LST1-6c puts
the same body behind the real screen (done in LST1-6c: `ListDetailView` renders `ListDetailBody`).

`ListDetailBodyUITests` (LST1-6b, in `Full`, not pixel based) pins the body's accessibility contract at runtime on the
same host (page helper `Pages/ListDetailBodyScreen.swift`, identifiers in `UITestIdentifiers.ListBody`): shopper (the
spent cell's label is the content model's, a row's label carries its state words, Buy buttons exist for open and partly
bought items only), over budget (`list.sentence` label includes the chip words "Over budget"), recipient and viewer (no
`.buy` element, no `list.stat.*`, no state word in any row or sentence label, no surprise item, viewer has no
`list.add`), archived (no `list.add`, no Buy). `list.chip` and `list.item.<id>.pill` are not queryable: the chip tag
and the pills are drawn but hidden from VoiceOver, because spec 10 makes the sentence and each row one element (see the
note in spec 02 section 13).

`ListDetailScreenUITests` (LST1-6c, in `Full`, not pixel based) drives the REAL wired screen from the Dashboard with the
standard fixture (page helper `Pages/ListDetailScreen.swift`, identifiers in `UITestIdentifiers.ListBody`): header, sentence,
groups and stat cells, back to the Dashboard; tapping an item opens Item detail; plus opens Add item; the menu shows only the
rows of the persona (owner: Edit, Members, Archive; member: Members, Leave) and Members opens the members sheet; Buy opens
Record Purchase for that item and Cancel returns; the item view persists across a relaunch and does not change the
Dashboard's view; the stale banner shows after a failed pull to refresh and Retry clears it (fixture `dashStale`, whose
list repository now also scripts `fetchListDetail`: answers, throws, answers); a recipient has no Buy, no cell and no state
word. `ItemStatusIdentifierUITests` is the positive control for the E2E viewer absence checks (state words and `list.stat.*`).

Plans are `ChristmasTracker/Smoke.xctestplan` (SignInSmokeUITests only), `E2E.xctestplan`, `Full.xctestplan` (all UI
tests: the smoke test and the reset test; the Xcode template tests were deleted) and
`Unit.xctestplan` (the default plan, unit tests). Results are written to
`build/ui-test-results/` (gitignored), stamped with the commit, a dirty flag, the plan, the repeat
count and the seconds of each run.

The full `scripts/verify.sh` runs Smoke once (`--quick` skips it); the five-run flake check
(`ui-test.sh <plan> --repeat 5`) stays a per-story requirement.

## Never run two test runs at once

Two runs on the same simulator (same derived data, same runner and app bundle ids) kill each
other: the first run dies with `Test crashed with signal kill` or `Runner encountered an error`.
`scripts/test.sh`, `scripts/ui-test.sh` and `scripts/verify.sh` therefore share a lock
(`scripts/lib/sim-lock.sh`, directory `/tmp/ct-sim.lock`, override with `CT_SIM_LOCK_DIR`).

- A second run exits 4 immediately with `another test run (<script>, pid <pid>) is using the
  simulator; ...`. Wait for the first run to finish, then start yours.
- `CT_SIM_LOCK_WAIT=<seconds>` makes a run wait (polling every 2s) up to that long instead of
  failing fast.
- A lock whose owner process is dead is cleared automatically.
- `verify.sh` holds the lock for its whole run; the scripts it calls recognize that and do not
  deadlock.
- Humans and agents share the one lock. Never delete the lock directory to get around it.

## Adding a screen's tests

1. Add the identifiers to the view and declare them in `UITestIdentifiers.swift`.
2. Add a page helper in `Pages/`.
3. Write the test class using `UITestLaunch.launchApp` with the fixture it needs.
4. Add the class to `Full` (automatic) and to `Smoke` only if it guards sign-in and launch.
5. Run the flake check.
