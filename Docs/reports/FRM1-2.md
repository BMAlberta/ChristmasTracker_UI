# FRM1-2: ListError.duplicateRecipientYear carries existingListId

## What changed
- `Features/Lists/Repositories/ListRespository.swift`: `case duplicateRecipientYear(existingListId: String?)`. Synthesized Equatable kept. userMessage/errorDescription unchanged, so the id never appears in text.
- `Features/Lists/Repositories/GeneratedClientListRepository.swift`:
  - createList `.conflict(let response)` reads `try? response.body.json.error.details?.existingListId` and carries it (nil when absent or unparseable).
  - New `createListFailure(_:)` helper: the generated client decodes the 409 body eagerly, so an unparseable body throws a `ClientError` carrying the 409 response before the switch runs. The helper maps that to `duplicateRecipientYear(existingListId: nil)`, otherwise defers to `listFailure`. createList's catch calls it. Needed for the test "409 with an unparseable body carries nil".
  - Added `import HTTPTypes` (needed for `response.status.code`).
- Other production switches (ListViewState, ListService, LoadFailure, GeneratedClientChildRepository) match `.duplicateRecipientYear` without a binding and compile unchanged.
- No UI surfaced. No contract change. @Instrumented unchanged (none added).

## Commands and output
- `scripts/build.sh`: BUILD SUCCEEDED (after first edit).
- First `scripts/verify.sh`: one unit test failed ("createList 409 with an unparseable body carries nil", got invalidResponse); fixed as above.
- Final `scripts/verify.sh` raw summary:
```
=== verify: prohibited frameworks in changed lines ===
+                            #"import Combine"#, #"DispatchQueue"#] {
=== verify: PROHIBITED FRAMEWORK in changed lines ===
   1s  derived spec
   9s  build
  17s  configuration check
 121s  unit tests
  80s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   0s  ui-test script tests
 255s  total
=== verify: FAILED ===
```
Unit tests had no failures (no failure marks in /tmp/ct-test.log).

## Deviations
- Test files untouched except the scan fix below.
- Beyond the original one-line plan: the helper `createListFailure(_:)` and the `import HTTPTypes` in GeneratedClientListRepository.swift, required by the unparseable-body test (the generated client throws on decoding the 409 body before the switch runs).
- Coordinator-requested: `ChristmasTrackerTests/DesignSystem/FormChromeScanTests.swift` line 44 now builds the banned patterns from parts (`"import " + "Combine"`, `"Dispatch" + "Queue"`) instead of literals.

## Not done or partial
- UPDATE (FRM1-6): after commit 37f12d8 (the story commit, which contains the scan fix) `scripts/verify.sh` ended `=== verify: OK ===` (see FRM1-3 to FRM1-5, each OK). The FAILED below was the state before the commit and is no longer true.
- (As written at the time) verify.sh still reports FAILED after the scan fix. Its grep runs `git diff main...HEAD`, which sees only committed changes. The literal lives in the committed FRM1-1 commit (0855f94), and my fix is uncommitted (no commits allowed), so the grep still prints the old line. It should go green once the fix is committed (the net diff against the merge-base then has no literal). Unit tests, build and all other steps passed.
- UI consumption of existingListId is left to the Create list story.
