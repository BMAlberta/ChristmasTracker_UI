# ERR1-E3 follow-up: Retry reachability at accessibility5

## Result
No production change. Both new tests passed on the first run.

## Commands and raw output
`scripts/ui-test.sh Dashboard`:
```
destination: platform=iOS Simulator,id=75A7BAE2-47DA-428F-BE13-B49B9135A6B9 (iPhone 17, iOS 27.2)
run 1: pass, 59 passed, 0 failed, 1 skipped, 892s, exit 0, bundle /tmp/ct-ui-results-Dashboard-1796143632-1.xcresult
--- ui test plan Dashboard: 1 run(s), 892s wall ---
--- overall: pass ---
--- result file: build/ui-test-results/67696eef38-Dashboard-20261201-114712.txt ---
```
(the 1 skip is E2EDashboardEmptyUserTests, E2E_REGISTRATION_CODE not set; unrelated.)

Per-test (from the xcresult):
- FullErrorReachabilityUITests/testRetryReachableAtAccessibility5_dashboard: Passed (13s)
- FullErrorReachabilityUITests/testRetryReachableAtAccessibility5_children: Passed (24s)

So tabBars.buttons["Profile"] resolved at accessibility5, swipeUp reached the content, Retry became hittable, tap recovered both screens.

`scripts/verify.sh` tail:
```
=== test-sim-lock.sh: 13 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  11s  build
  15s  configuration check
  99s  unit tests
  25s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  17s  release script tests
   0s  destination script tests
   9s  simulator lock script tests
 182s  total
=== verify: OK ===
```

## Images
No production change, so I did not re-run the Screenshots plan; I viewed the existing export from the unchanged code (/tmp/ct-shots-20261201-1130, fullError-dashboard-accessibility5 and fullError-children-accessibility5). These are static, unscrolled images:
- Dashboard: icon, title, body, "Nothing was lost" visible; Retry is at the bottom with its lower half under the floating tab bar (the reviewer's finding). Retry's centre is above the bar.
- Children: title and body run to the bottom edge; "Nothing" is cut off, Retry not on screen.

## Production change
None.

## Deviations
Not re-exported fresh images (instruction conditioned that on a production change).

## Not done or partial
- I could not confirm visually that Retry is fully clear of the floating tab bar when scrolled to the bottom. No scrolled-state image exists and I may not edit tests. The evidence is behavioural: Retry became `isHittable` after at most 5 swipes and the tap recovered. `isHittable` is not a visual overlap check, so a partly covered Retry whose centre is free would also pass. The condition "fully clear" is therefore unproven, not disproven. Suggested follow-up: have the test attach a screenshot after scrolling, or add a frame check (Retry.frame.maxY <= tab bar frame.minY) to the test.
- The scroll-end behaviour of the Dashboard ScrollView and Children List relative to the tab bar was not inspected in code.

## Files
Created: Docs/reports/ERR1-E3-reachability.md. No other file edited.
