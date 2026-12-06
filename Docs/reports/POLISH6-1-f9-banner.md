# POLISH6-1 (F9): no-cache load banner is Retry only

## What changed

- `Features/Lists/ViewState/ListDetailLoadBannerPresentation.swift`: when the availability is `.unavailable` (items failed, nothing cached) every list detail load banner (stale and others) offers `[.retry]` only. The message is unchanged ("Couldn't load the items." for the stale banner). With cached items the actions are exactly as before (`[.retry, .dismiss]`).
- `ListDetailBannersView.swift` and `ListDetailItemsAvailability.swift`: no edit needed (the view already passes the availability to the presentation).
- Dismissed-load tracking (`DismissedLoads`, owned by `ListDetailView`): nothing can add to it in the no-cache case now, because the Dismiss button is gone. It is reset on appear, pull and Retry. Not edited (out of scope).
- Tests: `ListDetailLoadBannerPresentationTests` (updated `stale`, new `retryOnlyWithoutCachedItems`: unavailable gives `[.retry]`, available gives `[.retry, .dismiss]`, for the stale and a server banner); UI test `ListDetailScreenUITests/testItemsLoadFailure_bannerHasRetryAndNoDismiss` (fixture `listItemsError`: Retry present with label "Retry", no `Dismiss` button).

## Commands and raw output

Red run before the change:

```
scripts/test.sh ChristmasTrackerTests/ListDetailLoadBannerPresentationTests
--- tests: 3 passed, 2 failed, 0 skipped ---
FAIL ...retryOnlyWithoutCachedItems(): ... actions → [retry, dismiss]
FAIL ...stale(): unavailable.actions == [.retry] ... → [retry, dismiss]
```

Green after:

```
--- xcodebuild exit status: 0 ---
--- tests: 5 passed, 0 failed, 0 skipped ---
```

UI (3 tests: the new one and the two existing items-failure tests):

```
scripts/ui-test.sh Full --only ListDetailScreenUITests/testItemsLoadFailure_bannerHasRetryAndNoDismiss --only ...isNotAnEmptyListAndTryAgainRecovers --only ...bannerSaysCouldntLoadTheItemsAndNothingSaysPullDown --workers 1
run 1: pass, 3 passed, 0 failed, 0 skipped, 48s, exit 0
--- overall: pass ---
```

verify:

```
=== verify: prohibited frameworks in changed lines ===
 259s  total
=== verify: OK ===
```

## Deviations

- The UI test was not run red first: the Dismiss button existed before, so it would have failed, but only the unit test was run red. The unit test is the red-first proof.
- The rule applies to every load banner while the items are unavailable, not only the stale one (a server-error banner with no cache also loses Dismiss).
- The UI test looks the button up as `app.buttons["Dismiss"]` (the button has no identifier); it sits in `ListDetailScreenUITests`, not a page helper, to stay in scope.

## Not done or partial

- `scripts/ui-test.sh Smoke --repeat 5` flake check was not run (one UI test added; verify ran Smoke once, green).
- The Screenshots plan was not run (by instruction).
- The non-stale banner has no `list.banner.retry` identifier (unchanged); the UI test uses the stale banner of `listItemsError`.
