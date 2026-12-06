# POLISH7 report: header avatar cap (G1) and banner button check (G2)

See `Docs/handoffs/2026-12-06-ios-to-brian-polish7.md` for the findings.

## What changed
`AppSize.headerAvatarMax` (72), `AvatarTile.maxSize`, header wiring, `list.header.avatar` identifier, tests.

## Commands and raw output
- `scripts/ui-test.sh Full --only ListDetailBodyUITests`: run 1: pass, 7 passed, 0 failed, 0 skipped.
- `CT_SCREENSHOT_MATRIX=full scripts/ui-test.sh Screenshots --only ...` (recipient, emptyRecipient, purchase errorBanner, staleBanner): pass, 4 passed, 0 failed.
- `scripts/verify.sh`: `=== verify: OK ===` (unit tests 133s, ui smoke 61s, total 249s).

## Deviations
See the handoff.

## Not done or partial
- G2 not changed, as briefed. No fail-first run of the G1 tests. No frame with a person-initial tile at accessibility 5.
