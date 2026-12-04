# UIT-SP-1: diagnosis of the "Save Password?" sheet in the UI tests (backlog B-5, B-5b, B-7)

Date: 2026-12-04. Branch `feat/ui-test-save-password`, created from `main` at a26b7e9 (the LST1 merge).

## Precondition deviation (Step 0)

The brief says `git status` is clean at the start. It was not: the working tree already carried five files of Brian's
design work, which this package does not touch and never stages:
`ChristmasTracker/ChristmasTracker.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` (modified),
`Docs/design/ios-design-language.md` (modified), `Docs/design/ios-spec-02-list-detail.md` (modified),
`Docs/design/ios-spec-03-item-detail.md` (untracked), `Docs/design/polish-list-2026-12-04.md` (untracked).
Brian chose: create the branch from `main` and leave those files alone. The branch did not exist, so the session created it.

Baseline (`scripts/verify.sh` on the branch, before any change): build succeeded; configuration check OK; unit tests
6675 passed, 0 failed, 0 skipped (151 s of test execution); UI smoke 1 passed (81 s wall, 3 workers); the TrackerAPI package
tests ran after that (output not read in full: the verify summary was cut at the package build).

## a. Which sign-in path the tests use

Every UI test, in the mock lane and in the E2E lane, signs in through the REAL login form: it taps `login.emailField`,
types, taps `login.passwordField`, types, taps `login.signInButton` (`Pages/LoginScreen.swift:33-40`). There is no seeded or
mocked signed-in state: `UITestLaunch.arguments` (`UITestLaunch.swift:18-31`) has no such argument and
`UITestLaunchOptions.parse` (app, `UITestSupport/UITestLaunchOptions.swift:56-94`) has no such flag. The mock only decides
whether the sign-in succeeds (`MockAuthenticationRepository.login`).

Helpers and tests that go through the form:

| Helper | Used by |
|---|---|
| `DashboardUITestCase.signInAndWait` (`DashboardUITestCase.swift:41-49`, calls `LoginScreen.signIn`) | every Dashboard class and, through `launchDashboard`, every `ListDetail*` class (`ListDetailUITestCase.swift:28`), both screenshot-pack bases, the relaunch tests (`relaunchKeepingState`) |
| `LoginScreen.signIn` called directly | `SignInSmokeUITests`, `ResetStateUITests`, `DashboardStateUITests` (line 51), `DashboardFullErrorUITests`, `FullErrorReachabilityUITests`, `FullErrorScreenshotPackUITests` |
| `LoginScreen.signIn` in the E2E lane | `E2EWriteListTests`, `E2EDashboardPersonaTests`, `E2EDashboardEmptyUserTests`, `E2EReadOnlyViewerTests` (real API, same form) |

`LoginScreen.signIn` ends with `dismissSavePasswordPromptIfPresent(timeout: 3)` (`LoginScreen.swift:39,45-50`): an
unconditional wait of up to 3 s for `app.buttons["Not Now"]`, after every sign-in, whether or not a sheet appears.

## b. When the sheet appears (measured)

Method: a throwaway test (never committed, deleted before this commit) signed in twice in one test, on a fresh clone
(`scripts/ui-test.sh Full --only <test> --workers 2`; with workers 1 the run uses the base simulator, not a clone).
Pass 1 is the first sign-in on the fresh clone ("cold"), pass 2 is a second launch and sign-in in the same clone ("warm").
Time is from tapping Sign In. Two fresh clones:

| Clone | Pass | Dashboard shown | "Not Now" button exists (sheet up) |
|---|---|---|---|
| 1 | cold | 1.52 s | 4.59 s |
| 1 | warm | 1.59 s | 2.66 s |
| 2 | cold | 1.54 s | 4.65 s |
| 2 | warm | 1.71 s | 2.79 s |

Result: the sheet appears on EVERY sign-in, not only on fresh clones. On a cold clone it arrives about 4.6 s after the tap,
1.6 s AFTER the 3 s wait in `LoginScreen.signIn` has expired (the leading hypothesis is right). On a warm clone it arrives
at about 2.7 s: inside the 3 s wait, but with only about 0.3 s of margin, which explains the "sometimes later taps"
(B-5b) when the machine is busy. The sheet is also always LATER than the dashboard (about 1.5 s), so a test that continues
the moment the dashboard is visible always races it. A longer or smarter wait does not fix this: the sheet is a system
remote view, it may or may not appear, and a wait that is long enough costs seconds on every sign-in.

## c. Why the sheet appears

The production login form (read only, not changed): `Features/Authentication/Views/LoginView.swift:236-237` email
`TextField` with `.textContentType(.emailAddress)`; `:257-263` password `SecureField` (and the "show password" `TextField`)
with `.textContentType(.password)`. A two-field form with a `.password` content type, followed by a successful sign-in that
removes the form from the screen, is exactly what iOS offers to save. Save Password is a feature for real users, so the
form and its content types stay as they are. The mock lane takes the same path, so the sheet appears there too.

## d. Do B-7 and DSH12 have the same cause?

Each run ALONE on a fresh clone (`--only <test> --workers 2`), result bundles inspected, the screen recording of the
failure played back:

| Test | Result | Failure text | What the recording shows |
|---|---|---|---|
| `DashboardScrollKeptUITests/testDSH12_scrollPositionIsKeptWhenTheDensityChanges` | failed (87 s) | "the page did not scroll; the test would be vacuous" | Dashboard loaded, then "Save Password?" slides over it; the test's drag lands on the sheet. SAME CAUSE |
| `DashboardStateUITests/testDSH10_stale_failedRefreshShowsBannerKeepsDataAndRetryClearsIt` | failed (99 s) | "the stale banner did not appear after a failed refresh" | The recording ends with "Save Password?" over the dashboard. SAME CAUSE |
| `DashboardAccessibilityUITests/testDSH14_largeText_accessibility5DarkLayoutHoldsInEveryDensity` | failed (84 s) | "the plus button is not reachable at the largest text size" | The recording ends on the dashboard with NO sheet (the failure came before the sheet would have appeared). Not shown to be this cause: it may be a separate large-text reachability issue |

So DSH12 and DSH10 share the cause; DSH14 is NOT shown to (the sheet is not in its recording), so B-7 stays open for
`testDSH14` unless it still fails after the fix. Note: the exported "final hierarchy" of DSH12 had no sheet either: the
test run ended before the sheet appeared in that snapshot, so the video, not the hierarchy, is the evidence.

## e. Options and recommendation

1. Sign in WITHOUT the credential form (a seeded signed-in state in the mock lane): the system never sees a login, so no
   sheet. Removes the cause for the ~all tests that only need a signed-in app, and saves the typing and the 3 s wait.
2. A non-credential content type on the login fields in UI-test mode: needs an edit to the production `LoginView`
   (even if guarded), which the brief forbids. Not chosen.
3. Disable password saving per simulator in scripts/: not shown to be reliable per fresh clone (clones live in a separate
   device set that xcodebuild creates and removes per run, so a setting made beforehand does not reach them). Not chosen.

Recommendation: option 1. Plan:
- App seam (smallest possible, non-production, same pattern as the other `-uiTest*` flags): a flag `-uiTestSignedIn` parsed
  in `UITestLaunchOptions` (returns `.none` in production), consumed where the root decides between login and tabs
  (`ContentView`, which is not the login form and not `ChristmasTrackerApp.swift`): when set and not yet authenticated it
  signs in once as the mock user through the existing `AuthenticationService.login`.
- Tests: `UITestLaunch.launchApp(signedIn:)`, used by `DashboardUITestCase.launchDashboard` (so the Dashboard and ListDetail
  families, the large majority) and `relaunchKeepingState`. The classes that exist to test sign-in keep the real form:
  `SignInSmokeUITests`, `ResetStateUITests`, `DashboardStateUITests` (its direct sign-in), the three FullError classes,
  and the E2E lane. Those tests must handle the sheet deterministically: since the sheet appeared on every measured
  sign-in, `LoginScreen.signIn` waits (bounded, event-based) for the "Not Now" button, taps it, and waits until it is gone,
  instead of the unconditional 3 s wait. An interruption monitor is not used.
- Risk written down for the handoff: the real-login path is then covered only by those few tests.

## Evidence kept

Result bundles of the runs above were in `/tmp/ct-ui-results-Full-1796420074-1.xcresult` and the five that follow it
(`...186`, `...285`, `...390`, `...480`); `/tmp` is not durable, so the numbers and observations above are the record.
