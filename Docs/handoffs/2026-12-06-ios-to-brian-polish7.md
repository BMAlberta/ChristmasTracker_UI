# POLISH7 handoff (iOS to Brian)

Branch `feat/polish7-header-avatar` from main (47dcc2f). One commit. Not pushed. Report: `Docs/reports/POLISH7-header-avatar.md`. Pack: `/tmp/polish7-pack` and `/tmp/polish7-pack.zip` (8 PNGs; /tmp only), manifest in `Docs/reports/POLISH7-manifests/`.

## Contract issues found
None. No API change.

## G1: fixed
The list detail header avatar tile (initial tile and own-list gift tile) is capped at 72pt: new token `AppSize.headerAvatarMax`, applied through a new optional `maxSize` on `AvatarTile` (default nil, so the Dashboard, Members, Archived and empty-card tiles are unchanged). The header passes the token. The stacked layout at accessibility sizes is unchanged. The tile frame has the identifier `list.header.avatar` for tests (an empty overlay, same pattern as the group tile).
Tests: UI tests assert 40pt at the default size and at most 72pt (and more than 40) at accessibility 5 for `recipient` and `emptyRecipient`; a unit test pins the token. Both UI tests pass.
Looked at on screen: recipient and emptyRecipient, accessibility 5, light and dark (4 frames). The tile is about 72pt, above the title, nothing else moved.

## G2: checked, not changed
Retry and Dismiss are `Button` with `.buttonStyle(.bordered)` and the app tint (`InlineErrorBanner.buttons`). No design-system token sets the fill; it is the system bordered fill. The label is the app AccentColor (`AccentColor` asset).
Measured from the frames (pixel samples, WCAG contrast):

| Mode | Label | Pill fill | Label on fill | Pill on banner | Banner |
|---|---|---|---|---|---|
| Light | #1F4D3A | #CBC7C4 (grey) | 5.73:1 | 1.34:1 | #F1E2E2 |
| Dark | #4FA58A | #33453D | 3.44:1 | 1.49:1 | #292523 |

The light and dark values are the same in the purchase error banner and the items (stale) banner.
Design language 5.6: Secondary is a surface fill, 1.5pt line border, same size as primary (54pt, 48 compact), radius 18. The banner button has no fill token, no border, a capsule shape, 44pt min height. It does not match 5.6. The grey fill is the system tint fill, which reads as disabled next to the pink banner. 5.6 has no banner-specific variant.
Dark label contrast 3.44:1 is below 4.5:1 for text (above 3:1, which applies to bold text of 14pt or more; the label is semibold 17pt).
Decision for you: restyle banner buttons as the 5.6 secondary (surface fill and border, in a banner-sized form), or define a banner variant in the design language.
Frames: purchase error banner and items (stale) banner, light and dark (4 frames), all looked at.

## Not verified
- G1 with a person-initial tile (a non-own list): neither scenario has one at accessibility 5; it uses the same code path. The "Tommy's Wishes" initial tile at the default size appears in the items-banner frames and looks unchanged.
- Accessibility 5 banner frames were not packed (not asked).
- I did not run the G1 tests against the old code, so I did not see them fail first.

## Deviations
- Added `maxSize` to the shared `AvatarTile` and a `list.header.avatar` identifier (not named in the brief; needed for the cap and the test).
- The G2 "items banner" is the stale banner ("Couldn't update. Showing saved data.", Retry and Dismiss), the only items banner with both buttons.
- Pack kept in /tmp, as for POLISH6.

## For the API team
Nothing.

## PROGRAM.md section 9
POLISH7 done on branch: G1 fixed (header avatar capped at 72pt); G2 checked, banner buttons do not match 5.6 secondary (grey system fill, label 5.73:1 light and 3.44:1 dark), decision needed.
