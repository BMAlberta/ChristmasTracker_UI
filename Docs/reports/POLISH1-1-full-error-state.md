# POLISH1-1: full-error state (A3, A4)

Solo mode. Branch `feat/polish-dsh1-lst1`. Not committed (the Orchestrator commits).

## What changed

- `DesignSystem/Spacing/AppRadius.swift` (holds `AppSize`): new tokens `fullErrorRetryHeight` 48, `fullErrorRetrySidePadding` 24, `fullErrorOpticalCenter` 0.4, `fullErrorBottomInset` 96.
- New `DesignSystem/Components/FullErrorStateLayout.swift`: `FullErrorStateMetrics` (pure `topOffset`, `retryExtraHorizontalPadding`) and `FullErrorStateOpticalLayout` (one-child `Layout`, card centre at 40% of the height, never above the top, never clipped).
- `DesignSystem/Components/FullErrorStateView.swift`: the card is now inside a `ScrollView` (`.basedOnSize` bounce) whose content has a minimum height equal to the scroll view's height (measured with `onGeometryChange`), so a card that fits sits at the optical centre and a taller one (accessibility 5) scrolls. A 96pt bottom inset sits inside that minimum height. Retry is 48pt tall (token) and has 24pt each side of the label (the shared `PrimaryButtonStyle` pads 16, the label adds the 8 difference from `FullErrorStateMetrics`). Public API and `PrimaryButtonStyle` unchanged.
- `Features/Dashboard/Views/DashboardView.swift`: the `.error` state is rendered outside the Dashboard's own `ScrollView` (inside the same `Group`, which keeps `dashboard.root`, `.refreshable` and `.task`), so there is no nested scroll. The unreachable `.error` case stays in `stateContent` because the switch must be exhaustive.
- Tests: new `ChristmasTrackerTests/DesignSystem/FullErrorStateLayoutTests.swift` (tokens, 40% centring, clamps, 24pt maths); `FullErrorStateSourceScanTests` (the 44pt pin became a 48pt pin on `AppSize.fullErrorRetryHeight`, new scan for ScrollView, bottom inset and `topOffset`); `FullErrorStateViewRenderTests` (44 became the 48 token); `ChristmasTrackerUITests/FullErrorReachabilityUITests.swift` extended (both `testRetryReachableAtAccessibility5_*` now assert Retry is at least 48pt tall and, after scrolling to the end, clear of the tab bar; no new test of the same thing).

## Call sites

Gate 1 said ListDetailView already wraps the state in a ScrollView. It does not (it applies `.safeAreaInset(edge: .top)` only), so it needed no change. The other 9 sites compile untouched. Hosts that scroll already (Stats, PurchaseHistory, CreateList, Children `List` row) give the component an unspecified height, so its inner scroll view takes its content height and the card renders as before (no centring there, as before). I did not run those screens visually; only Dashboard and Children were exercised by UI tests.

## Commands and raw output

Red first: `scripts/test.sh ChristmasTrackerTests/FullErrorStateLayoutTests` before implementing:

```
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
WARNING: no tests ran
```
(build failed on the missing tokens and metrics, the expected reason.)

Unit, after implementing (FullErrorStateLayoutTests, FullErrorStateSourceScanTests, FullErrorStateViewRenderTests):
```
--- xcodebuild exit status: 0 ---
--- tests: 25 passed, 0 failed, 0 skipped ---
```

UI, `scripts/ui-test.sh Dashboard --only FullErrorReachabilityUITests --workers 1`: pass, 2 tests (dashboard, children) after the fixes below.
UI, `scripts/ui-test.sh Dashboard --only DashboardFullErrorUITests --workers 1`: pass, 1 test.
Only these two UI classes were run.

Attempts (stuck detector):
1. First design: `ViewThatFits` (optical layout, else ScrollView). Dashboard test failed twice ("Retry is not hittable after 5 swipes up at accessibility5 (Dashboard)"; the second was a one-test rerun at `--workers 1`, so a real failure). Cause: ViewThatFits measured the card without the width and chose the clipped, non-scrolling branch.
2. Replaced with an always-scrolling `ScrollView` plus a measured minimum height. Reachability passed; my new tab bar assertion failed (`809.3 > 791.0`): the swipe loop stops as soon as Retry is hittable, short of the scroll end. Different signature, so the third attempt was allowed.
3. The test scrolls to the end (two more swipes) before asserting clearance. Green.

`scripts/verify.sh` raw summary:
```
=== test-ui-test.sh: 31 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  10s  build
  15s  configuration check
 121s  unit tests
  63s  ui smoke
   8s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   1s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 239s  total
=== verify: OK ===
```

## Deviations

- The bottom inset is inside the content's minimum height, so the optical centre is 40% of the area minus 96pt, not of the full area (about 38pt higher on a 780pt screen). Done so a host that gives the view its own height cannot grow it each pass.
- Retry's 24pt side padding is built as the style's 16 plus an 8 extra on the label (derived from the tokens and unit tested), because changing `PrimaryButtonStyle` would affect every primary button.
- Gate 1 premise about ListDetailView was wrong (see Call sites).
- I used one `cat` heredoc and one `echo` by mistake in a no-op command (CLAUDE.md command habits); it touched only `/tmp`.

## Not done or partial

- No screenshot was taken (no booted simulator with the app running at the end), so the optical centre is proven by unit maths only, not visually. The `FullErrorScreenshotPackUITests` pack was not run.
- Not run: UI tests for the other call sites (Stats, PurchaseHistory, CreateList, Budget editor, Item detail, List detail); the nested-scroll behaviour in Stats, PurchaseHistory and the Children list row is reasoned, with Children covered by `testRetryReachableAtAccessibility5_children`.
- The full UI plans were not run.
