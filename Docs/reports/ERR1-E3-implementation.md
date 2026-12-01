# ERR1-E3 implementation (childrenFullError fixture, full-error screenshot pack)

## What changed
- `MockFixture.childrenFullError` (raw "childrenFullError"): standard data, first `childrenOfUser()` throws `ChildError.server`, later calls answer. Default delay kept.
- `MockListRepository`: `fetchChildrenScript: [Bool]? = nil` init parameter, `fetchChildrenCalls` counter, consumed in `childrenOfUser()` like `fetchListsScript`.
- `MockFixture.makeListRepository(currentYear:)`: `.childrenFullError` uses `[false, true]`. `budgetSeed` returns nil for it. `MockDashboardData.lists(for:year:)` no-data arm returns nil for it.
- `Docs/process/ui-test-conventions.md`: pack is 43 images, two classes (6 new `fullError-<dashboard|children>-<light|dark|accessibility5>`).

## Files
Edited:
- `ChristmasTracker/ChristmasTracker/App/UITestSupport/MockFixture.swift`
- `ChristmasTracker/ChristmasTracker/App/UITestSupport/MockDashboardData.swift`
- `ChristmasTracker/ChristmasTracker/Features/Lists/Repositories/MockListRepository.swift`
- `Docs/process/ui-test-conventions.md`
Created: `Docs/reports/ERR1-E3-implementation.md`
(Test-writer files untouched by me; tests not edited.)

## Commands and raw output
- `scripts/test.sh`: `--- tests: 6031 passed, 0 failed, 0 skipped ---`, xcodebuild exit 0, bundle /tmp/ct-results-1796141496.xcresult
- `scripts/ui-test.sh Screenshots`: `run 1: pass, 6 passed, 0 failed, 0 skipped, 802s, exit 0, bundle /tmp/ct-ui-results-Screenshots-1796141625-1.xcresult`
- Export: `xcrun xcresulttool export attachments --path /tmp/ct-ui-results-Screenshots-1796141625-1.xcresult --output-path /tmp/ct-shots-20261201-1130` (fresh folder). Exported 9+9+9+10+3+3 = 43 attachments (the 10th in dashOver is `dashOver-light-detailed-lower`, existing). Manifest: `/tmp/ct-shots-20261201-1130/manifest.json`. The 6 new images exist with the right suggested names: fullError-children-{light,dark,accessibility5}, fullError-dashboard-{light,dark,accessibility5}.
- `scripts/ui-test.sh Dashboard`: `run 1: pass, 57 passed, 0 failed, 1 skipped, 851s, exit 0`
- `scripts/verify.sh` summary:
```
 0s  derived spec
 11s  build
 13s  configuration check
 100s  unit tests
 25s  ui smoke
 6s  TrackerAPI package tests
 0s  import audit
 18s  release script tests
 1s  destination script tests
 8s  simulator lock script tests
182s  total
=== verify: OK ===
```
(unit tests inside verify: 6031 passed, 0 failed; smoke 1 passed.)

## Deviations
None from the requested design. Exported image file names are UUIDs; the attachment names are in the manifest/suggested names.

## Not done or partial
- I viewed only one image (fullError-children-light): centered, icon, title, message, Retry visible, tab bar shown. I did not view the other 5 new images (dark, accessibility5, dashboard variants); the design reviewer should.
- Retry tap is not exercised by the UI tests.
- Not committed (as instructed). `scripts/test.sh`'s count is unchanged-by-me comparisons not made against the pre-change run, since the red baseline was not compiled.
