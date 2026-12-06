# POLISH6 Gate 1

Package: List detail and Dashboard polish. Branch `feat/polish6-list-detail-dashboard-polish` from main (`43e130f`). Source: spec 02 section 17 items 14 and 16, design language 3.2. Fixtures and mocks only; no contract or API change. Solo weight for every story (no auth, Keychain, flag-driven visibility, purchase confirmation or repository change). No new interface except where noted.

## Stories (one commit each, in order)

| Story | Items | Scope (files or folders) | New interface |
|---|---|---|---|
| P6-1 | F9 | `Features/Lists/Views/ListDetailBannersView.swift`, `Features/Lists/ViewState/ListDetailItemsAvailability.swift` and the load-banner presentation it uses (`ListDetailLoadBannerPresentation`), their unit tests, one UI test | No |
| P6-2 | F10, F11, F12 | `Features/Lists/Components/ListGroupHeader.swift`, `Features/Lists/ViewState/ListGroupHeaderState.swift`, `Features/Lists/Views/ListMembersSheet.swift`, `Features/Purchases/Views/RecordPurchaseQuickForm.swift`, `Features/Purchases/ViewState/RecordSheetCostRowPlacement.swift`, their unit and UI tests | No |
| P6-3 | F13 | `App/UITestSupport/*` (seeded hue mapping for UI-test launches), `Features/Dashboard/Services/PersonHueAssigning.swift` only if a gap is found, hue tests | No (a seed constant for UI-test launches) |
| P6-4 | V1, V2, V3, pack | Screenshot pack tests under `ChristmasTrackerUITests/`, production fixes only if a V item fails on screen | No |

## Acceptance criteria

- F9: no cached items: banner "Couldn't load the items." with Retry only (no Dismiss), stays until a retry succeeds. Cached data: Retry and Dismiss unchanged. Unit test on the banner state for both; UI test: Retry present, Dismiss absent in the no-cache scenario.
- F10: at accessibility sizes the group icon tile is at most 44pt (assert tile height, not a ratio); normal sizes about 24pt, 8pt radius.
- F11: at accessibility 5 the Members avatar's top aligns with the name block's top, three-line name (assert frames).
- F12: at accessibility 5, both states (empty and typed): label bottom above field top, field width at least 60% of the sheet width. No "label midY within the field" check.
- F13: hue persistence is already built (see finding). Add the fixed seeded mapping for UI-test and screenshot launches; unit tests for same id same hue after the store is recreated, and two new ids differ until the palette is used up.
- V1 to V3: look at the frames; fix only what fails.

## Finding before work

`PersistedPersonHueAssigner` (UserDefaults key `dashboard.personHues`) already assigns by first-seen order over `PersonHue.assignmentOrder`, persists across instances, and is cleared at sign-out (`SessionClearable`) and by the UI-test launch reset. Its tests (`PersistedPersonHueAssignerTests`) already cover persistence across instances and in-order distinct assignment. Remaining F13 work is the deterministic seed for UI-test runs.

## Stuck and scope rules

Stuck detector: 3 attempts, a repeated error signature stops. Anything outside the scoped list halts and is reported.
