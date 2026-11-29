# UI test conventions

UI tests live in `ChristmasTracker/ChristmasTrackerUITests/`. They are XCTest, run only through the
test plans below, and are not part of `scripts/test.sh` or `scripts/verify.sh` (decision for the
human: add Smoke to verify.sh later).

## Identifiers

- Format `<screen>.<element>`, lower camel case, for example `login.emailField`, `dashboard.root`.
- Written as a string literal in the view. Never built from display text, never with string
  interpolation or `+`.
- A data id is appended only through `AccessibilityID.make("dashboard.listRow", id: list.id)`, which
  gives `dashboard.listRow.<id>`. The base must be a plain literal. The view scan tests enforce this.
- Every identifier a UI test uses is declared once in `UITestIdentifiers.swift`.

## Page helpers

One struct per screen in `Pages/` (`LoginScreen`, `DashboardScreen`). It holds the `XCUIApplication`,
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
| `-uiTestAnimationsOff` | Animations disabled. Reduce Motion is recorded in `UITestLaunchOptions.reduceMotion` only; no view reads it. |
| `-uiTestResetState` | Before anything is built: clear the Keychain, enrollment-history UserDefaults and the network cache. See the warning below. |
| `-uiTestDynamicType <size>` | One of xSmall, small, medium, large, xLarge, xxLarge, xxxLarge, accessibility1 to accessibility5. |
| `-uiTestAppearance <light or dark>` | Forces the color scheme. |
| `-mockFixture <name>` | Selects the mock data set (below). |
| `-mockVersionState <state>` | Update screens (existing flag). |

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

## Lanes

- Mock: app in mock mode with a fixture. Deterministic, no server. This is the only lane built so far.
- Fixture: reserved for tests against recorded server responses.
- E2E: reserved for tests against a real test server.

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
```

Plans are `ChristmasTracker/Smoke.xctestplan` (SignInSmokeUITests only), `Full.xctestplan` (all UI
tests: the smoke test and the reset test; the Xcode template tests were deleted) and
`Unit.xctestplan` (the default plan, unit tests). Results are written to
`build/ui-test-results/` (gitignored), stamped with the commit, a dirty flag, the plan, the repeat
count and the seconds of each run.

The full `scripts/verify.sh` runs Smoke once (`--quick` skips it); the five-run flake check
(`ui-test.sh <plan> --repeat 5`) stays a per-story requirement.

## Adding a screen's tests

1. Add the identifiers to the view and declare them in `UITestIdentifiers.swift`.
2. Add a page helper in `Pages/`.
3. Write the test class using `UITestLaunch.launchApp` with the fixture it needs.
4. Add the class to `Full` (automatic) and to `Smoke` only if it guards sign-in and launch.
5. Run the flake check.
