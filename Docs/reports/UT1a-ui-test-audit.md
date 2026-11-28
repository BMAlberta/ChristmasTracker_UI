# UT1a: UI test foundation audit (read-only)

Branch: `chore/ut1a-ui-test-audit` (from `main`). No production or test code changed; `scripts/verify.sh` not run.

## Verdict: GO for UT1b, with prerequisites

GO. The mock stack is rebuilt per launch, a one-line-class seam already exists, and the UI test target builds and runs green on the agent simulator. The blockers below are all inside UT1b's own scope (they are things UT1b must build), but UT1b must include them.

Prerequisites / concrete blockers for UT1b:

1. **The scheme skips the UI target.** `ChristmasTracker.xcscheme` line 45 has `skipped = "YES"` for `ChristmasTrackerUITests`, with `shouldAutocreateTestPlan = "YES"` (line 31) and no `.xctestplan` file. `xcodebuild -only-testing:ChristmasTrackerUITests` fails with "isn't a member of the specified test plan or scheme". UT1b must either flip `skipped` to `NO` (then `scripts/test.sh` stays unit-only because it passes `-only-testing:ChristmasTrackerTests` by default) or add a test plan. The `.xcscheme` is a project file, so it needs an explicit scope decision.
2. **The only UI tests are the Xcode template** (`testExample`, `testLaunchPerformance`, `testLaunch` with screenshot). They assert nothing.
3. **Almost no identifiers exist** (see section 1). Sign in, tab bar, Stats, Budgets, Purchases, item detail, Profile (except one row) have none. The scan tests forbid data in identifiers, so per-row ids (`row-<id>`) are not an option; tests must locate rows by label/text or by a fixed identifier plus index, or the scan rules must be relaxed in a deliberate decision.
4. **Default mock data lacks several scenarios** (section 2): no archived or viewer list in the default seed, no person near or over limit, no empty list. Fixture lane needs named scenarios.
5. **Fixture seam needs a new launch-argument read** (section 2). The mode override already works via `-apiModeOverride mock` outside production.
6. **A script entry for the UI lane** is needed (no `scripts/` path runs UI tests today); a one-off invocation needs the scheme change from item 1.
7. Persistent state (Keychain, UserDefaults enrollment history, `FirstLaunchWipe`) survives between launches on the same simulator; UI tests need a reset strategy (see section 2).

## 1. Identifier inventory

Command: `grep -rn "accessibilityIdentifier" "ChristmasTracker/ChristmasTracker"` (36 matching lines in 11 production files, including `App/ConfigurationErrorView.swift`). Of those, 35 are `.accessibilityIdentifier("...")` calls with string literals, and 1 is a call fed by a parameter (`CreateListView.swift:194`, `.accessibilityIdentifier(identifier)`). That parameter is supplied only by two literal arguments at lines 157 (`createList.nameField`) and 166 (`createList.themeField`); these are parameter sites, not calls, and do not match the grep (the parameter declaration is at line 180). So there are 37 literal identifiers in total (35 + 2); none is computed from data ids.

| File | Line | Identifier |
|---|---|---|
| App/ConfigurationErrorView.swift | 23 | configurationError.message |
| Lists/Views/EditListView.swift | 113, 120, 139, 169, 183, 205, 222 | editList.nameField, editList.themeField, editList.visibilityPicker, editList.cancelButton, editList.saveButton, editList.coOwnerEmailField, editList.removeCoOwnerButton |
| Lists/Views/AddMemberView.swift | 44, 56, 72, 86 | addMember.emailField, addMember.rolePicker, addMember.cancelButton, addMember.addButton |
| Lists/Views/ListDetailView.swift | 62, 382 | listDetail.editButton, listDetail.archiveButton |
| Lists/Views/CreateListView.swift | 85, 99, 125, 157(param), 166(param), 218, 241 | createList.cancelButton, createList.createButton, createList.recipientPicker, createList.nameField, createList.themeField, createList.visibilityPicker, createList.yearStepper |
| Lists/Views/MembersSectionView.swift | 77, 92, 150 | listDetail.addMemberButton, listDetail.leaveButton, listDetail.removeMemberButton |
| Dashboard/Views/DashboardView.swift | 45, 205, 289 | dashboard.newListButton, dashboard.segmentPicker, dashboard.listRow |
| Profile/Views/ProfileView.swift | 209 | profile.childrenRow |
| Items/Components/ItemsSectionView.swift | 41, 63 | listDetail.itemsUnavailable, listDetail.addItemButton |
| Children/Views/AddChildView.swift | 49, 56, 62, 72, 88, 102 | addChild.firstNameField, lastNameField, displayNameField, relationshipPicker, cancelButton, saveButton |
| Children/Views/ChildrenView.swift | 93 | children.addButton |

Naming pattern: a consistent `<screen>.<element>` camelCase style already exists (`editList.saveButton`, `listDetail.addItemButton`). Suffixes: `Field`, `Picker`, `Button`, `Stepper`, `Row`. Caveat: `dashboard.listRow` is one literal shared by every row (not unique), and the `listDetail.*` prefix is used by files under Lists and Items.

Screens with no identifiers: Sign in (`LoginView`), Registration, Forgot password, Biometric setup, tab bar (`TabBarView`, three tabs: Dashboard, Stats, Profile; locatable only by label), Dashboard content other than the three above, List detail beyond the buttons listed, Item detail (`ItemDetailView`), AddItemView, EditItemView, Record purchase and Manage purchase views, Budget editor/duplicate, Stats and spend-by-person, Purchase history, Profile (except `profile.childrenRow`), UpdateRequired. There is no Help screen in the app (only text matches for the word "help").

Scan-test files that reference identifiers (all under `ChristmasTrackerTests/Features/`):

| File | Rule it pins |
|---|---|
| Lists/ListViewScanTests.swift (lines 25, 56-57, 204-239) | List and dashboard views: no `accessibilityIdentifier(` with interpolation or `+` concatenation (no list data in identifiers) |
| Children/MembersChildrenViewScanTests.swift (lines 45-47, 291-298, 433-472) | (d) no interpolation/concatenation in Lists, Children, Profile views; (h) every identifier in EditListView is a constant dotted name, and `editList.removeCoOwner*` must exist |
| Children/ChildrenDeleteViewScanTests.swift (lines 32-33, 303-310) | (e) every identifier in the Children files is a plain string literal (call count equals literal count) |
| Purchases/RecordPurchaseViewScanRules.swift (line 92-96) and RecordPurchaseViewScanTests.swift (107-110, 376) | No Log/print call and no interpolated identifier in the record-purchase views, model and ItemDetailView |
| Budgets/BudgetViewScanRules.swift (81-83) and BudgetViewScanRuleTests.swift (94-112) | No interpolated identifier in budget views (static identifiers allowed) |

(Seven files match; two of them are the rules helpers paired with a tests file, so the distinct scan suites are five groups.) Net effect: identifiers must be static literals. Adding static ids for new screens is compatible; per-item ids are not.

## 2. Mock data

Files: `PreviewContent/MockData.swift` (old preview-only `GiftList` samples, not used by the app's mock mode; Dashboard preview at `DashboardView.swift:377`), plus the real mock stack:

- `Features/Lists/Repositories/MockListRepository.swift` (actor; lists in `MockListData`, lines 353-520)
- `Features/Items/Repositories/MockItemRepository.swift` (actor; `MockItemSeed.items` lines 225-258)
- `Features/Budgets/Repositories/MockBudgetStore.swift` (actor; seed lines 44-74), `MockBudgetRepository`, `MockStatsRepository`
- `Features/Purchases/Repositories/MockPurchaseRecorder|Manager.swift`, `PurchaseHistory/Repositories/MockPurchaseHistoryRepository.swift`, `Authentication/Repositories/MockAuthenticationRepository.swift` (final class), `Children`, `Members`, `LinkPreview`, `Core/API/MockAppVersionRepository.swift`.

Scenario coverage in the default seed (`makeMock` uses `MockListRepository()`, so `withMockData: true`, `includeAllScenarios: false`, lines 31-40):

| Scenario | In default data? | Notes |
|---|---|---|
| Viewer list (viewer is not owner/recipient) | No (default). Yes in `allScenarios` | Default seed (`MockListData.allLists`, line 513) = child list (owner), blind self list, member list (`mock-list-member`, viewer is MEMBER on someone else's list). `viewerMemberList` (`mock-list-viewer`, line 480) and `publicNonMemberList` exist only with `includeAllScenarios: true`. Items for them are already seeded (lines 248-251), and `MockListRepository.capabilities(forListId:)` (line 44) reads `allScenarios`, so item flags already work. |
| Archived list | No (default). Yes in `allScenarios` | `archivedList` `mock-list-archived` (line 505) with items (lines 255-257). In a default session a list becomes archived only by archiving through the UI (`deleteList`, line 194-209). |
| Person near/over budget limit | No | Current year budget total 1000: Tommy limit 600 spent 150.50; Jordan limit 300 spent 79.99; Pat has spend 25 but no limit (`MockBudgetStore.swift` lines 57, 69-72). Nobody is near or over. The over-budget branch exists in `view()` (lines 181-191) but no seed reaches it. Year is `Calendar.current` at launch (`ChristmasTrackerApp.swift:114`), not fixed. |
| Empty list | Not seeded | Every seeded list has items. A new list created through the UI has 0 items (`MockListRepository.swift` line 113). `MockListRepository(withMockData: false)` yields an empty dashboard. |
| Items in several purchase states | Yes | Statuses available, purchased, partial, wrapped, gifted across the child, self, member lists (`MockItemSeed` lines 227-257). Blind lists hide the raw status (`hidden()`, MockItemRepository.swift line 176). Off-list items also present. |

Reseed per launch: yes. There is no global mutable state. `AppDependencies.makeMock` (`ChristmasTrackerApp.swift:104-135`) builds new actor instances (`MockListRepository`, `MockPurchaseStore`, `MockBudgetStore`, etc.) each time it is called, and it is called once per process from `ChristmasTrackerApp.init()` via `AppDependencies.resolve(...)` (lines 335-340; mock branch line 195). The seeds are immutable `static let` values, so a relaunch always starts from the seed. Mock repos use a 0.5 s default delay (`MockListRepository.swift` line 23, `MockItemRepository.swift` line 35), a latent cost for every UI step but not a blocker.

Where a launch-argument fixture seam would hook:

- `ChristmasTrackerApp.swift:330-334`: there is already a launch-argument-style debug input, `-mockVersionState <ok|recommended|required|requiredNoLink>`, read from `UserDefaults.standard` (launch arguments of the form `-key value` populate UserDefaults), gated to mock mode and parsed with `environment:` so release builds ignore it. A `-mockFixture <name>` read next to it is the smallest seam.
- `ChristmasTrackerApp.swift:104` `makeMock(versionState:)`: add a `fixture:` parameter and choose list seed (`includeAllScenarios:`/custom `[ListDetail]`), `MockBudgetStore` seed, and item seed there. `MockItemRepository.init` hard-codes `MockItemSeed.items` (line 47) and `MockBudgetStore.init(currentYear:)` hard-codes its seed, so those two would need an optional seed parameter (production-file edits in UT1b scope).
- `AppDependencies.resolve(...)` (line 180) passes the version state through; the fixture would travel the same path.
- `AppConfiguration.swift:57-74` `resolveAPIMode` and `AppConfiguration.swift:127-130` (`UserDefaults "apiModeOverride"`): a test can already force mock with `-apiModeOverride mock` when `APP_ENVIRONMENT` is not production (Debug xcconfig already has `API_MODE = mock`, `APP_ENVIRONMENT = development`; QA likewise; Release `Config.xcconfig` is real/production at lines 35-36). The E2E lane can use `-apiModeOverride real`, with base URL from `Config-Debug.xcconfig` line 15 (`http://localhost:3010`, not the planned port 3011; E2E needs a base-URL override or a config change, as `AppConfiguration.apiBaseURL` has no launch-arg override).
- Not an environment-container hook: services are injected via `.environment(...)` at `ChristmasTrackerApp.swift:492-501`, built from `dependencies` in `init`; the fixture decision belongs before that, in `makeMock`.

State that survives across launches on one simulator (affects test isolation): `UserDefaultsEnrollmentHistory` (line 410), Keychain, `FirstLaunchWipe` (line 278), the NetworkCache. Mock login accepts any email (stable user derived from the email) except `fail@example.com`, `fail@test.invalid`, `expired@test.invalid` (`MockAuthenticationRepository.swift` lines 44-49). Note the mock auth user is `stableUser(for: email)` while list data uses `mock-user-me` as the current user, which UT1b should confirm is consistent for the fixtures.

## 3. Existing UI test target

`ChristmasTracker/ChristmasTrackerUITests/`:

- `ChristmasTrackerUITests.swift`: Xcode template. `testExample` launches the app with no assertion; `testLaunchPerformance` measures launch.
- `ChristmasTrackerUITestsLaunchTests.swift`: `testLaunch` launches, attaches a "Launch Screen" screenshot; `runsForEachTargetApplicationUIConfiguration = true`, so it runs once per UI configuration (4 runs observed).

Wiring: `ChristmasTracker.xcscheme` (shared, `xcshareddata/xcschemes`) TestAction: `ChristmasTrackerTests` with `skipped = "NO"` (line 34); `ChristmasTrackerUITests` with `skipped = "YES"` (line 45); `shouldAutocreateTestPlan = "YES"` (line 31). No `.xctestplan` anywhere (`find` found only the shared scheme and one user scheme `xcuserdata/brian.xcuserdatad/xcschemes/Christmas Tracker (Real).xcscheme`).

Scripts:

- `scripts/lib/destination.sh` `resolve_destination`: the newest iOS runtime that has an available iPhone (runtimes with the same version are pooled); prefers "iPhone 17 Pro" on that runtime, else the first iPhone by name. Observed here:
  `destination: platform=iOS Simulator,id=75A7BAE2-47DA-428F-BE13-B49B9135A6B9 (iPhone 17, iOS 27.2)`. (`scripts/test-destination.sh` is a stub-based self-test of that library, not a runner; I read it and did not run it.)
- `scripts/test.sh` pre-boots that device, then runs `xcodebuild test -scheme ChristmasTracker -parallel-testing-enabled NO` with `-only-testing:ChristmasTrackerTests` by default (line 27), or the arguments given. UI tests are not run because of that default plus the scheme's `skipped = "YES"`; the script does not mention UI tests except a comment (line 10) that the booted device helps later UI runs. `scripts/test.sh ChristmasTrackerUITests` would hit the same scheme error as below.

## 4. Agent-run feasibility

Same destination as the scripts: `id=75A7BAE2-47DA-428F-BE13-B49B9135A6B9` (iPhone 17, iOS 27.2, already Booted). Flags mirror `scripts/test.sh` (`-derivedDataPath`, `-resultBundlePath`, `-parallel-testing-enabled NO`, `-skipPackagePluginValidation`). No permission denial occurred.

Attempt 1: `-only-testing:ChristmasTrackerUITests` against the repo project. Exit 70, immediate:

```
xcodebuild: error: Failed to build project ChristmasTracker with scheme ChristmasTracker.: Tests in the target “ChristmasTrackerUITests” can’t be run because “ChristmasTrackerUITests” isn’t a member of the specified test plan or scheme.
```

Attempt 2: `-only-testing:ChristmasTrackerUITests/ChristmasTrackerUITests/testExample`. Identical error. Same signature as attempt 1 (stuck rule: stop retrying this path).

Attempt 3 (different approach, not the repo): to measure feasibility without editing the repo, I copied `ChristmasTracker/` into the session scratchpad (`.../scratchpad/uiaudit/`), symlinked `LocalPackages` and `Docs`, and flipped only `skipped = "YES"` to `"NO"` in the copy's scheme. Same flags, same destination, derived data `/tmp/ct-derived-uiaudit` (cold build). Result: PASS.

Raw tail:

```
Test Case '-[ChristmasTrackerUITests.ChristmasTrackerUITestsLaunchTests testLaunch]' passed (5.922 seconds).
Test Suite 'ChristmasTrackerUITestsLaunchTests' passed at 2026-11-28 17:49:19.551.
	 Executed 4 tests, with 0 failures (0 unexpected) in 25.039 (25.042) seconds
Test Suite 'ChristmasTrackerUITests.xctest' passed at 2026-11-28 17:49:19.552.
	 Executed 6 tests, with 0 failures (0 unexpected) in 63.243 (63.253) seconds
Test Suite 'All tests' passed at 2026-11-28 17:49:19.552.
	 Executed 6 tests, with 0 failures (0 unexpected) in 63.243 (63.254) seconds
** TEST SUCCEEDED **
xcodebuild test ... 537.43s user 51.72s system 392% cpu 2:30.14 total
```

Wall time: 2m30s total including a cold build of app and UI test bundle; about 68 s of testing (6 tests: `testExample`, `testLaunchPerformance` (measure runs several launches), and `testLaunch` x4 UI configurations). Per-launch cost is roughly 5-8 s. Result bundle: `/tmp/ct-ui-audit-3.xcresult`. The failing attempts' bundles `/tmp/ct-ui-audit-1.xcresult`, `-2.xcresult` hold no tests. Takeaway: an agent can run UI tests headless with the existing scripts' destination; the only obstacle is the scheme's skip flag. A large UI suite will be slow (about 6 s per launch), so UT1b should favor fewer launches with many steps, and keep unit tests on `scripts/test.sh`.

## Deviations

- Attempt 3 used a scratch copy of the project (outside the repo) with a modified scheme, rather than the repo itself, because the repo scheme skips the UI target and this task forbids code changes. Nothing in the repo was changed except this report.
- Task named "six scan-test files"; seven files match the identifier grep (two are rules helpers); grouped as five rule sets in section 1.
- The identifier count in section 1 was corrected after Gate 2 review (was 33 call sites in 10 files plus ConfigurationErrorView; actual is 36 grep lines in 11 files).
- Used `xcrun simctl list devices available -j` (read-only) to understand the destination resolution, and ran the library's `resolve_destination` via `bash -c 'source ...'` to print the destination (no `scripts/test-destination.sh` run, which only tests stubs).

## Not done or partial

- The repo's own UI target was not run green; only the scratch copy was. The repo scheme must change before `-only-testing:ChristmasTrackerUITests` works in-tree.
- Screens' real layout was not inspected through the simulator, so what the Login screen exposes to XCUITest (labels for fields and buttons) is unverified; the launch screenshot attachment exists in `/tmp/ct-ui-audit-3.xcresult` but was not opened.
- Whether mock login's `stableUser` ids match `MockListData.currentUser` (`mock-user-me`) was not verified.
- The E2E lane (port 3011, real API) was not examined beyond the base-URL finding; no server was contacted.
- Docs/process/testing-conventions.md and Docs/epics/README.md were not read in full (not needed for the findings above).
