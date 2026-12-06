# POLISH6-3: F13 person hue persistence

## Finding (read, no code change to the assigner)
- `PersistedPersonHueAssigner` (Features/Dashboard/Services/PersonHueAssigning.swift) persists the id-to-hue map in
  UserDefaults key `dashboard.personHues`, assigns by `mapping.count % 8` in `PersonHue.assignmentOrder`, and never
  reassigns a saved hue. No change needed.
- Production does not wipe it on launch. `FirstLaunchWipe` removes only the `savedEmail` default (explicit keys, no
  `removePersistentDomain`; grep finds no `removePersistentDomain` in app code). `LiveLaunchStateResetter` is only
  built inside `if uiTest.resetState` in ChristmasTrackerApp.swift, and `UITestLaunchOptions.parse` returns `.none`
  in production. The only other clear is sign-out (`SessionClearable`, kept as is).

## What changed
- New `App/UITestSupport/UITestPersonHueSeed.swift`: `UITestPersonHueSeed.people` (19 mock/scenario person ids in a
  fixed order; person n gets `assignmentOrder[n % 8]`), `storedMapping`, `apply(to:)`, and
  `UITestLaunchOptions.seedPersonHuesIfRequested(into:)` (guard `resetState`; `.none` in production).
- `ChristmasTrackerApp.swift`: one line after the reset and density lines calls
  `uiTest.seedPersonHuesIfRequested(into: .standard)`.
- Decision: an id outside the seed continues from `mapping.count` (existing rule), i.e. slot `people.count % 8`.
- The seed is a separate seam, not inside `resetAll()`, so `resetClearsHues` (reset leaves an empty store) still holds.
- Tests: new `ChristmasTrackerTests/App/UITestSupport/UITestPersonHueSeedTests.swift` (7 tests: contents, seeded hues
  in reverse lookup order, unseeded continues, seed replaces stale map and keeps unrelated keys, no seed without the
  reset flag, no seed in production, source scan that production code never names the seed and the method is guarded).
- Existing coverage cited (no new test added): (a) `persistsAcrossInstances`, `continuesCounting`; (b) `assignmentInOrder`
  (8 distinct), `wraps` (9th wraps) in PersistedPersonHueAssignerTests.

## Commands and raw output
`scripts/test.sh ChristmasTrackerTests/UITestPersonHueSeedTests`
```
--- xcodebuild exit status: 0 ---
--- tests: 7 passed, 0 failed, 0 skipped ---
```
`scripts/verify.sh`
```
--- tests: 6853 passed, 0 failed, 0 skipped ---
   0s  derived spec
  10s  build
  15s  configuration check
 119s  unit tests
  58s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  12s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 228s  total
=== verify: OK ===
```

## Deviations
- The implementation file was written together with the tests, so a separate red run (compile failure) was not captured.
- The seed applies only on launches with `-uiTestResetState`; a UI-test launch without it keeps whatever is stored.
- Seeded ids beyond eight share hues (19 ids, 8 hues); the first eight cover the people the dashboard and list
  detail frames use most.

## Not done or partial
- The Screenshots plan and UI plans were not run, so the pack frames were not re-captured. The sign-out clear still
  empties the seed within a run that signs out, so such a run falls back to first-seen order.
