# POLISH6 handoff (iOS to Brian)

Branch `feat/polish6-list-detail-dashboard-polish`, commits f242884 (F9), 028d551 (F10-F12), c0bb5d7 (F13), 66e541e (V1-V3 and pack). Not pushed. Reports: `Docs/reports/POLISH6-*.md`. Pack: `/tmp/polish6-pack` and `/tmp/polish6-pack.zip` (21 PNGs; /tmp only), manifest in `Docs/reports/POLISH6-4-manifests/`.

## Contract issues found
None. No API change.

## What changed
- F9: with no cached items every list detail load banner is Retry only. Cached data keeps Retry and Dismiss.
- F10: group header tile capped at 44pt (`AppSize.groupTileMax`). The heading became an accessibility container (`.contain`) so the tile frame can be tested; VoiceOver was not checked by hand.
- F11: Members avatar top-aligned at accessibility sizes.
- F12: no production change. The label-above layout already held in both states; the old beside-the-field bug did not reproduce. New tests guard it.
- F13: persistence already existed (`PersistedPersonHueAssigner`, cleared at sign-out). Added a fixed seeded mapping for UI-test launches only (`UITestPersonHueSeed`, 19 ids over 8 hues).
- V1, V2: look right on screen. V3: right in light and dark.

## Not verified or open
- V3 at accessibility 5 and accessibility 5 dark: Rows entries show no tile (`DashboardDenseEntryView.topLine` drops the avatar). Spec does not require it. Your call.
- F11 long name: no three-line fixture; the existing row wraps to two lines.
- V2: the lift is gentle; the tile sits on the header gradient.
- Out-of-list files touched: `ChristmasTrackerApp.swift` (one seed call) and `AppRadius.swift` (token).
- A UI-test run that signs out clears the seed.

## For the API team
Nothing.

## PROGRAM.md section 9
POLISH6 done on branch (F9-F13, V1-V3): F9-F11 and F13 fixed, F12 already correct, V3 at accessibility 5 shows no tile (decision needed).
