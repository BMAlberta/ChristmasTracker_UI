# UT1b: UI test foundation (mock lane)

## What changed
- Production (non-production only): `App/UITestSupport/` with `AccessibilityID`, `UITestLaunchOptions`
  (parse returns `.none` in production), `MockFixture`, `LaunchStateResetting` plus
  `LiveLaunchStateResetter` (Keychain generic and internet passwords via `LiveKeychainWiper`,
  `enrollment.*` UserDefaults, `NetworkCache.shared.clear()`), `UITestVisualOptions` (animations off via
  transaction and `UIView.setAnimationsEnabled`, Dynamic Type,
  preferred color scheme).
- `ChristmasTrackerApp.swift`: reads the options next to the `-mockVersionState` read, runs the reset
  (`Task.immediate`, synchronous stores clear before init continues) before dependencies are built,
  passes the fixture to `resolve` and `makeMock`, applies visual options at the root.
- `MockItemRepository.init(seed:)` and `MockBudgetStore.init(currentYear:seed:)`, both optional.
- Identifiers added: `login.emailField`, `login.passwordField` (both branches of the show/hide toggle),
  `login.signInButton`, `dashboard.root` (with `accessibilityElement(children: .contain)` so child
  identifiers are not overwritten).
- `ChristmasTracker.xcscheme`: UI testable `skipped = NO`; test plans Unit (default), Smoke, Full.
- `ChristmasTracker/Smoke.xctestplan`, `Full.xctestplan`, `Unit.xctestplan`; `scripts/ui-test.sh` (100755);
  `Docs/process/ui-test-conventions.md`.

## MockBudgetStore seed choice
`MockBudgetStore.Seed` (nested, Sendable): spend in cents for Tommy, Jordan and Pat, total budget and the
two limits. `.standard` equals the old hard-coded data; `.nearLimit` is Tommy 560.00 of 600 (93 percent),
Jordan 330.00 of 300 (over), Pat 25.00, total 1000. `init(currentYear:seed:)` with nil gives `.standard`.

## Scan rules changed (test-writer, unchanged by me)
Shared `AccessibilityIDScanPatterns` (interpolation, concatenation, literalOrHelperCall): an identifier
argument may not contain interpolation or `+` except exactly `AccessibilityID.make("literal", id: expr)`.
Used by ListViewScanTests, MembersChildrenViewScanTests, ChildrenDeleteViewScanTests,
RecordPurchaseViewScanRules (now also bans concatenation) and BudgetViewScanRules (now also bans
concatenation). No existing production view violated the stricter rule.

## Commands and raw output
- `scripts/test.sh`: `--- tests: 5649 passed, 0 failed, 0 skipped ---` (5598 before plus 51 new);
  one run measured 68s of test execution, verify.sh unit step 73s.
- `scripts/ui-test.sh Smoke --repeat 5`:
```
run 1: pass, 1 passed, 0 failed, 0 skipped, 19s
run 2: pass, 1 passed, 0 failed, 0 skipped, 18s
run 3: pass, 1 passed, 0 failed, 0 skipped, 18s
run 4: pass, 1 passed, 0 failed, 0 skipped, 19s
run 5: pass, 1 passed, 0 failed, 0 skipped, 19s
--- ui test plan Smoke: 5 run(s), 93s wall ---
--- overall: pass ---
```
- `scripts/verify.sh` summary:
```
 0s  derived spec
 9s  build
13s  configuration check
73s  unit tests
 1s  TrackerAPI package tests
 0s  import audit
13s  release script tests
 0s  destination script tests
109s  total
=== verify: OK ===
```
- Screenshot: the smoke test attaches nothing, so no lists screenshot from the run. A login screen
  screenshot taken by simctl is at
  `/private/tmp/claude-501/-Users-brian-Development-christmasTracker-mobile-ui/c49328b4-16fe-452e-b799-4b6008733f14/scratchpad/ut1b-login.png`
  (layout matches; not committed).

## Deviations
- Adding the UI target to the scheme required test plans in the scheme, and `scripts/test.sh` then needs a
  default plan holding the unit target. I added `Unit.xctestplan` (default) as a third plan. test.sh is
  unchanged and still unit-only (5649 tests, same timing band).
- `MockBudgetStore(currentYear:seed:)` is written on one line in `makeMock` because existing
  BudgetCompositionTests match the literal text `MockBudgetStore(currentYear:`. `MockFixture` exposes
  `budgetSeed` for that reason; `makeBudgetStore` uses it.
- `MockFixture.makeItemRepository(capabilities:)` takes an optional capabilities closure (default owner)
  so makeMock keeps per-list capabilities.
- `SkeletonView` was not changed: the app consults Reduce Motion nowhere today. Its repeating shimmer is
  covered by the disabled-animation transaction.

## Decisions for the human
- UI tests stay out of verify.sh for now.

## Gate 2 fix round
Warnings and how each was handled:
- Smoke assertion too weak: strengthened (test-writer). It now also waits for the login screen to be
  gone and a `dashboard.listRow` to appear.
- Unknown launch values were silently ignored: `UITestLaunchOptions` now has `rejectedArguments`
  (`<flag>=<value>` or `<flag>=<missing>`, argument order) and `isValid`. `ChristmasTrackerApp` calls
  `preconditionFailure("Invalid UI test launch arguments: ...")` when not valid. Production returns
  `.none`, which is valid, so it cannot trigger there. Valid parts are still applied.
- Xcode template UI tests: deleted (test-writer). `Full` is now the smoke test and the reset test.
- Reset not covered by a UI test: `ResetStateUITests` added (test-writer). Limitation: mock auth does not
  persist between launches, so the test cannot prove the reset alone (it would pass without it).
- W1 (`-uiTestResetState` wipes all generic and internet Keychain passwords): documented in
  `ui-test-conventions.md`, behavior not changed. Gate is "not production", not "mock mode".
- Dead code: `uiTestReduceMotion` environment value removed (no consumer; wiring SkeletonView was not
  trivially safe). `reduceMotion` stays in `UITestLaunchOptions` (tested) and is documented as recorded
  only. `MockFixture.makeBudgetStore(currentYear:)` kept: it has no production caller but
  MockFixtureTests exercise it; one-line comment added.

New counts and raw output:
- `scripts/test.sh`: `--- tests: 5661 passed, 0 failed, 0 skipped ---` (5649 plus 12 new).
- `scripts/ui-test.sh Smoke --repeat 5`: 23s, 20s, 21s, 21s, 21s, all pass; `5 run(s), 106s wall`.
- `scripts/ui-test.sh Full`: `run 1: pass, 2 passed, 0 failed, 0 skipped, 37s`; `overall: pass`.
- Fix-round (final) `scripts/verify.sh` summary:

```
   0s  derived spec
   9s  build
  12s  configuration check
  74s  unit tests (5661 passed, 0 failed)
   2s  TrackerAPI package tests
   0s  import audit
  12s  release script tests
   1s  destination script tests
 110s  total
=== verify: OK ===
```

Process note: The fix-round changes were initially left uncommitted after the squash; caught at Gate 2 re-review and amended into the single story commit.

The "Commands and raw output" counts above (5649, Smoke times) are from the first round.

## Not done or partial
- No lists-screen screenshot (see above).
- The Dynamic Type, appearance and fixture flags have unit tests only, no UI test yet.
- The reset is covered by a UI test that cannot prove the reset alone (mock auth does not persist).
- The failing-first (red) evidence for the original smoke test was not recorded.
- Unknown-value fail-fast is unit-tested at the parser only; the `preconditionFailure` in the app is not
  exercised by a test.
- No prohibited-framework check ran in verify.sh (no local master branch).
