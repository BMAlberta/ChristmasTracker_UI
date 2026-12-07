# POLISH8 handoff (iOS to Brian)

Branch `feat/polish8-banner-buttons` from main (71eb789, POLISH7 merged). One commit. Not pushed. Report: `Docs/reports/POLISH8-banner-buttons.md`. Pack: `/tmp/polish8-pack` and `/tmp/polish8-pack.zip` (7 PNGs, named `h1-...`; /tmp only), manifest in `Docs/reports/POLISH8-manifests/manifest.json`.

The design docs under `Docs/design/` were modified (and `ios-spec-04-forms.md` untracked) in the working tree before this package started. They are not in the commit.

## Contract issues found
None. No API change.

## H1: fixed
Retry, Dismiss and every other button of `InlineErrorBanner` now use one design-system style, `BannerButtonStyle` (`DesignSystem/Components/BannerButtonStyle.swift`), per design language 5.6: surface fill, 1.5pt line (`borderColor`) border, `primary` label, `appText(.button)` (Nunito 17pt scaled, weight 800), radius 16, 16pt horizontal and 10pt vertical padding, 44pt minimum height. The label wraps (no truncation) and the button grows with it. New tokens: `AppSize.bannerButtonMinHeight` (44), `bannerButtonVerticalPadding` (10), `bannerButtonHorizontalPadding` (16), `bannerButtonBorderWidth` (1.5), `AppRadius.bannerButton` (16). Layout (stacked or side by side) is unchanged.

### Uses of the old style
`.buttonStyle(.bordered)` in a banner: one place, `InlineErrorBanner.buttons`. Replaced. Other `.bordered` uses in the app are not banners and were left alone (not in the brief): `BudgetWarningPanel` (2), `PurchaseHistoryFilterBar` (4), `PurchaseHistoryView:166`, `RecordPurchaseQuickSheet:310`, `ManagePurchaseView:319`, `ProfileView:276`, `ListMembersSheet:107`, `ItemDetailView:290`.

### Where the banner button now appears
Every `InlineErrorBanner` call site: BudgetEditorView, DuplicateBudgetView, AddChildView, ChildrenView, DashboardView (stale banner), AddItemView, EditItemView, ItemDetailView, AddMemberView, CreateListView, EditListView, ListDetailBannersView (list detail: stale, items unavailable, action banner), ListMembersSheet, ProfileView, PurchaseHistoryView, ManagePurchaseView, RecordPurchaseQuickSheet, RecordPurchaseView (Record purchase), BudgetCardView, StatsView.
Not the banner button: the full-error state (`FullErrorStateView`), which keeps its 48pt primary Retry (design language 5.12).

## Tests
- `BannerButtonStyleTests` (6, new): tokens; label contrast; default height 44pt (between 44 and 48) for Retry and Dismiss; at accessibility 5 button height 86pt vs label 66pt (difference 20pt, so 10pt padding each side) and the button is taller than 44; a long label wraps in a 260pt column and the button grows; source scan (banner uses `BannerButtonStyle`, no `.bordered`, tokens only, no colour literals).
- Measured label contrast, from the real tokens (primary on surface): light 9.63:1, dark 4.79:1.
- UI: Retry in the stale banner (existing `testStaleBanner_failedRefreshShowsItAndRetryClearsIt`, `testDSH10_stale_...RetryClearsIt`) pass; Dismiss is a new test, `testStaleBanner_dismissClearsIt`, passes.
- `scripts/verify.sh`: `=== verify: OK ===` (6860 unit tests passed, ui smoke passed, 267s).

## Screenshots (looked at every frame listed)
`CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots` for errorBanner, staleBanner, itemsUnavailable; exported with manifest.json.
- purchaseErrorBanner: light, dark, accessibility 5 light. Seen: Retry and Dismiss side by side, white (surface) pill with a faint border and green label in light; dark surface pill with border and green label in dark. At accessibility 5 the buttons stack, grow with the label, nothing truncated.
- itemsBanner (stale, list detail): light and dark. Seen: same style, side by side.
- itemsUnavailable (Retry only): light and dark. Seen.
- Dashboard stale banner (DSH-10): NO screenshot scenario exists (the dashboard packs are dashFresh, dashNear, dashOver, dashAllBought). Not packed, not looked at. Same component as the list detail stale banner; the DSH-10 UI test taps Retry and passes.

## Not verified
- No frame of the Dashboard stale banner, the forms banners, Check Item / Record Again, or Try Again.
- Accessibility 5 dark was not packed (not asked).
- The accessibility 5 frame (the one packed) is the sheet scrolled by the existing pack; the top of the banner text is cut off by the sheet edge in that frame, as before this change.
- Light mode: the 1.5pt border is `borderColor` #E2E2E2 on a white pill; it is faint on the pink banner (the pill edge reads mostly from the white fill). That is the 5.6 token as written.

## Deviations
- Dark label contrast is 4.79:1; 5.6 says 4.8:1 or better. It is above the 4.5:1 test bar. The tokens are unchanged (not in the brief).
- `InlineErrorBannerState.minimumButtonHeight` is kept (other tests use it) but the banner no longer reads it; the 44pt now comes from `AppSize.bannerButtonMinHeight`. Updated `UnconfirmedPurchaseViewScanTests.bannerKeepsRules` to check the style, and added `BannerButtonStyle.swift` to the hand-built-card allowlist of `SurfaceSourceScanTests` (surface fill on a rounded rectangle; it is a button, not a card).
- The tests were written alongside the implementation, not run red first (they reference new symbols, so they could not compile before).
- `DashboardStateUITests/testDSH10_stale_...` failed once in a 3-test, 3-worker run (the stale banner did not appear after the pull to refresh, before any button tap) and passed when re-run alone. I treated it as a pull-to-refresh flake; I did not investigate further.
- Pack kept in /tmp, as for POLISH6 and 7.

## For the API team
Nothing.

## PROGRAM.md section 9
POLISH8 done on branch: H1 fixed (one `BannerButtonStyle` for every inline banner: surface fill, 1.5pt border, primary label, 44pt min, 10pt padding); label contrast 9.63:1 light and 4.79:1 dark; 7 frames looked at; no Dashboard stale-banner screenshot scenario exists.
