# POLISH8 report: banner buttons (H1)

See `Docs/handoffs/2026-12-06-ios-to-brian-polish8.md` for the findings, the list of uses and the frames.

## What changed
New `BannerButtonStyle` and tokens (`AppSize.bannerButton*`, `AppRadius.bannerButton`); `InlineErrorBanner` uses it instead of `.bordered`. Tests: `BannerButtonStyleTests`, `ListDetailScreenUITests.testStaleBanner_dismissClearsIt`; two existing scan tests adjusted (`UnconfirmedPurchaseViewScanTests`, `SurfaceSourceScanTests`).

## Commands and raw output
- `scripts/test.sh ChristmasTrackerTests/BannerButtonStyleTests`: `tests: 6 passed, 0 failed, 0 skipped`.
  Measured: `BANNER_BUTTON_CONTRAST light: 9.629`, `dark: 4.787`; `BANNER_BUTTON_HEIGHT default Retry: 44.0`, `Dismiss: 44.0`; `a11y5 button 86.0 label 66.0`.
- `scripts/ui-test.sh Full --only ...` (3 stale-banner tests): run 1: fail, 2 passed, 1 failed (DSH-10, banner did not appear, line 33); re-run of DSH-10 alone: pass.
- `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only` (errorBanner, staleBanner, itemsUnavailable): `run 1: pass, 3 passed, 0 failed, 0 skipped, 235s`.
- `scripts/verify.sh`: first two runs FAILED (two scan tests that pinned the old banner source; fixed), third run `tests: 6860 passed, 0 failed, 0 skipped` and `=== verify: OK ===` (267s).

## Deviations
See the handoff.

## Not done or partial
- No Dashboard stale banner frame (no scenario). Forms banners, Check Item, Record Again and Try Again have no frame.
- No fail-first run of the new tests.
- The DSH-10 flake was not investigated.
