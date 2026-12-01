# ERR1-E3 red tests (full-error screenshot pack)

Nothing run, nothing committed. Red state = missing fixture (`MockFixture.childrenFullError` does not compile in the unit target; the UI test would hit an invalid `-mockFixture` launch and stop at launch).

## Chosen pushed screen: Children (a `List` row)

Reached: sign in, dashboard loads, Profile tab, `profile.childrenRow`. `ChildrenView` renders `FullErrorStateView` as a row of its `List` (the riskiest container for `maxHeight: .infinity`). Stats was rejected: `MockStatsRepository` reads a store that never throws, so it would need a new failure seam in a second place. Children needs only a script on the one `MockListRepository` it already shares.

## Files

Added:
- `ChristmasTracker/ChristmasTrackerUITests/FullErrorScreenshotPackUITests.swift` (class `FullErrorScreenshotPackUITests : DashboardUITestCase`, tests `testScreenshotPack_fullError_dashboard`, `testScreenshotPack_fullError_children`).
- `ChristmasTracker/ChristmasTrackerTests/App/UITestSupport/ChildrenFullErrorFixtureTests.swift` (Swift Testing, 4 tests on the fixture script).

Edited (tests and plans only):
- `ChristmasTracker/Screenshots.xctestplan`: `selectedTests` now also lists `FullErrorScreenshotPackUITests`.
- `ChristmasTracker/Full.xctestplan`: `skippedTests` also lists `FullErrorScreenshotPackUITests` (the pack stays out of Full, like the dashboard pack).
- `ChristmasTrackerTests/App/UITestSupport/MockFixtureTests.swift` and `DashboardFixtureLaunchTests.swift`: `caseCount` 19 to 20, and both assert `childrenFullError` is a raw value. (Without this the implementer's new case breaks them, as happened in E2.)

Xcode project uses synchronized groups, so the new files need no pbxproj edit.

## Images: the pack gains 6 (37 to 43)

Names, 3 variants each (light, dark, accessibility5 in light, same as the dashboard pack):
- `fullError-dashboard-light`, `fullError-dashboard-dark`, `fullError-dashboard-accessibility5`
- `fullError-children-light`, `fullError-children-dark`, `fullError-children-accessibility5`

Appearance and type go through `UITestLaunch.launchApp(... dynamicType:appearance:)` (`-uiTestDynamicType accessibility5`, `-uiTestAppearance light|dark`). Each variant is a fresh launch (reset state) and `app.terminate()` after the capture.

## Interface for the implementer (exact)

New `MockFixture` case:
- Case name `childrenFullError`, raw string `"childrenFullError"` (no other raw value; the launch parser uses `CaseIterable`, so no parser edit).
- Data: standard lists and items (so the dashboard loads and `mock-list-child` / seeded child exist). List fetch NOT scripted (`fetchListsScript` nil).
- Failing repository: the child repository path. `MockChildRepository.fetchChildren()` calls `MockListRepository.childrenOfUser()`; that is the call that must throw (`ChildError.server`) on the FIRST call and answer on the second and later (Retry succeeds, returning the seeded child). `ChildrenView` and `CreateListView` both go through `ChildService.loadChildren()`, but only Children is opened in this test.
- Suggested minimal change (implementer's call): add `fetchChildrenScript: [Bool]? = nil` to `MockListRepository.init` and consume it in `childrenOfUser()` (a `fetchChildrenCalls` counter, mirroring `fetchListsScript`); in `MockFixture.makeListRepository(currentYear:)` add `case .childrenFullError: MockListRepository(currentYear: currentYear, fetchChildrenScript: [false, true])`.
- Exhaustive switches to extend: `MockFixture.budgetSeed` (`nil`, like `dashFullError`) and the no-data arm in `MockDashboardData.lists(for:year:)` (return nil). The `otherFixturesAreFast` contract test needs delay <= 1 (default 0.5 is fine).
- `dashFullError` already exists and is reused unchanged for the Dashboard.

Existing identifiers/labels relied on (all exist): `dashboard.error`, button title "Retry", tab button "Profile", `profile.childrenRow`. The Children full error has no identifier (ChildrenView passes none); the test finds it by label `CONTAINS "Couldn't load your children"`. If the reviewers want an identifier, that is a production change plus an entry in `UITestIdentifiers.swift`.

## Not done or partial

- No test was run (neither unit nor UI), per instructions; the red state is inferred, not observed. The unit target will not compile until `childrenFullError` exists.
- The UI test asserts only that the full-error state and the Retry button appear. It does not verify centering, size, or the Retry tap; that is for the reviewer viewing the images.
- At accessibility5 the Children row might need scrolling on the Profile screen; a bounded swipe loop handles it, but it is untested. The tab button lookup `tabBars.buttons["Profile"]` at accessibility5 is also untested.
- The Stats screen and other containers are not covered (one pushed screen requested).
- `Docs/process/ui-test-conventions.md` still says the pack has 37 images and only `DashboardScreenshotPackUITests`; I did not edit docs. The handoff or implementer should update it (43 images, second class).
- `FullErrorScreenshotPackUITests` was not added to `Dashboard.xctestplan` on purpose.

## Follow-up: Retry reachability at accessibility5

Why: the acceptance reviewer saw Retry off screen (Children) or half covered by the floating tab bar (Dashboard) at accessibility5. Images cannot prove it is reachable by scrolling, so a UI test now does.

Files (test code and plan only; no production code):
- `ChristmasTracker/ChristmasTrackerUITests/FullErrorReachabilityUITests.swift` (new class, extends `DashboardUITestCase`).
- `ChristmasTracker/Dashboard.xctestplan`: added `FullErrorReachabilityUITests` to `selectedTests`. Nothing else edited. `Full.xctestplan` skips only the two screenshot packs, so Full runs the new class automatically. `Screenshots.xctestplan` was not touched and does not select it.

What each test asserts (both launch with `-uiTestDynamicType accessibility5` via `UITestLaunch`):
- `testRetryReachableAtAccessibility5_dashboard` (fixture `dashFullError`): sign in; `dashboard.error` appears; swipe up until the "Retry" button exists and `isHittable`; tap it; `dashboard.card.mock-list-child` appears and `dashboard.error` is gone.
- `testRetryReachableAtAccessibility5_children` (fixture `childrenFullError`, reached as in the pack: Profile tab, `profile.childrenRow`): the error element (label contains "Couldn't load your children") appears; swipe up until "Retry" exists and is hittable; tap; the error element and the Retry button are gone and `app.cells.firstMatch` exists (a child row or the empty-state row; both are List cells).

Swipe loop: `app.swipeUp()` on the whole app, at most 5 swipes, checking `exists && isHittable` before each swipe and once after the last. Failure message names the screen and the swipe count. (The Profile-row loop reuses the existing `scrollUntilHittable`, max 8.)

Gaps: no identifier exists for the Children error, the Children list or the Retry button, so label and button-title queries are used, as in the pack. "Content appears" on Children is the weak `cells.firstMatch` check; a Children row or empty-state identifier would make it exact.

Verification: `xcrun swiftc -parse` on the new file passes (syntax only). `scripts/build.sh` builds the app scheme only, so it does not compile the UI test target; I ran no build-for-testing and no UI plan. I could not observe red or green.

Not done or partial:
- I did not observe the tests red or green; their outcome is unknown. They may pass, fail on Retry never becoming hittable (a real layout defect), or fail for test reasons.
- The target was not compiled; only a syntax parse was done. Type errors against the page helpers are possible.
- `app.swipeUp()` scrolls whatever sits at the app centre, not an explicitly chosen scroll container. If the dashboard or List is not what that gesture hits, Retry could look unreachable falsely.
- A Retry that is hittable but under the floating tab bar may still count as hittable if XCUITest considers the point unobstructed; `isHittable` is not a visual overlap check. The Dashboard half-covered case is therefore not proven either way.
- At accessibility5 the tab bar collapses to a floating circle; `tabBars.buttons["Profile"]` (used by the Children path, as in the pack) may fail to resolve. That is an unverified risk and would fail the Children test before the Retry check.
- Not committed.
