# iOS handoff to Brian, 2026-12-05 (POLISH1: Dashboard and List detail polish)

Source: `Docs/design/polish-list-2026-12-04.md` (items A1 to A5, B1 to B13). Branch `feat/polish-dsh1-lst1`, from main, one commit per story, nothing pushed. Gate 1: `Docs/reports/POLISH1-gate1.md` and `POLISH1-5-gate1.md`. Per-story reports: `Docs/reports/POLISH1-*.md`.

## Contract issues found

None. No API, model or capability-flag change; `contract/STATUS.md` was CONFORMANT.

## What changed

| Story (commit) | Items | Result |
|---|---|---|
| POLISH1-0 (`0d87af7`) | Gate 1 | Spec and the design inputs committed |
| POLISH1-1 (`48c02e3`) | A3, A4 | Full-error state scrolls with a tab-bar inset, sits about 40% from the top, Retry 48pt. Dashboard renders its error outside its own scroll view |
| POLISH1-2 (`535352c`) | A1, A2, A5 | Tab was already "Lists" (stale comment fixed); legend swatch uses the bought colour; no-tone sentences use the gift icon on Dashboard and List detail |
| POLISH1-3 (`7deecd3`) | B1, B9, B10, B12 (B8, B13 pinned) | New archive copy (takes the recipient name), List detail glyphs, one-item rule 8, skeleton has no stat cells (tested). B8 and B13 were already built and already tested |
| POLISH1-4 (`e04e8eb`) | B4, B5, B6, B7, B11 | Round buttons capped at 56pt, avatar top-aligned, gallery rows equal height, non-breaking space before "·", neutral (Archived) chip border |
| POLISH1-5 (`483d3f5`) | B2, B3 | Grouped costs accepted (max 999,999.99), inline errors, LST-25; "Record anyway" is a named cranberry variant with no destructive role and a per-warning hint |

## Verification (honest status)

- `scripts/verify.sh` ended `=== verify: OK ===` after every story, run by the Orchestrator (last run: 6,776 unit tests passed, Smoke UI passed).
- Targeted UI classes that ran green: `FullErrorReachabilityUITests`, `DashboardFullErrorUITests`, `ListDetailLargeTextUITests`, `ListDetailItemViewUITests`, `ListDetailPurchaseUITests` and `ListDetailPurchasePathsUITests` (16 of 16, including LST-25), plus two Archive and skeleton tests in POLISH1-3. No Save Password interference was seen.
- Not run: the Full plan, the Screenshots plan and the E2E lane. No screenshot was looked at for any item; every visual result (centring, glyphs, tile alignment, equal gallery heights, chip border, bought-colour legend, gift icon, inline cost error, Record anyway) rests on unit tests and code reading. The Screenshots plan (plan step 3) is the first time these are seen.

## Deviations and decisions made in the package

1. Gate 1 said `ListDetailView` wraps the full-error state in a scroll view. It does not; only `DashboardView` needed a change.
2. The 96pt bottom inset is part of the full-error card's minimum height, so its optical centre is about 38pt higher than a strict 40%.
3. `ListDestructiveCopy.archive` gained a `recipientName` parameter (the old signature had only the list title, which would read "Tommy's Wishes's list").
4. B11 follows design language 5.5 literally: only the neutral tone (Archived) has the border. The quiet tone (Viewer, Co-owner, Shared with N, Not shared yet, also on Dashboard cards) has none. An implementer had widened it; the Orchestrator rejected that.
5. B3: once a cost error has been revealed it stays armed, so a later invalid edit shows it again at once (Gate 1 said a valid edit clears it). Deliberate: typing "1000000" digit by digit passes through valid values. Pinned by a test.
6. B3: the Submit button looks dimmed but stays tappable so a tap can reveal the error (nothing is sent). SwiftUI cannot add a not-enabled VoiceOver trait without disabling the button, so the label "Enter the total cost" and the error carry the meaning.
7. An approved scope extension: `RecordPurchaseFormValidityTests` listed "1,234.50" as invalid; it is now valid. The UI helper `BuySheetScreen.replaceCost` taps near the field's end so delete works.
8. The `ListDetailGalleryCardView` `maxHeight: .infinity` also applies to its preview and `ListDetailComponentGallery`, which still use `LazyVGrid`. Not looked at.
9. Process slips: a few subagents ran `cat`, `echo` or heredocs against the command habits (only `/tmp` touched). In POLISH1-3 and one B11 fix the test and production edits were made together, so no separate red run exists for those. The swiftui-expert-skill was used only where the Skill tool was available to the implementer.

## For the design chat

- `Docs/design/ios-spec-02-list-detail.md` lines 138 and 212 still say the Archive sheet says the list "cannot be restored"; section 15 item 1 has the new wording. The spec disagrees with itself.
- B3 follow-ups the spec does not cover: fr_FR (narrow no-break space) and en_IN (lakh grouping "1,00,000") are not tested and en_IN lakh is rejected with the "24.99" message; the "$1,000,000" in the too-large message is fixed text and ignores the currency; the error is announced to VoiceOver only when it first appears (a second tap or a change from one error to the other is silent); a tap that is invalid only because of the quantity reveals nothing.
- A small cosmetic warning from the review: in `ListDetailHeaderLayout.swift` the new `avatarAlignment` constant sits between an existing doc comment and the member it describes.

## Anything the API team must do

Nothing.

## Left over in the working tree (not mine)

`Docs/handoffs/2026-12-04-ios-to-brian-program-refresh.md` (untracked, appeared during the session, not committed) and the `Package.resolved` re-resolve (kept out of every commit).

## Next, per the agreed order

Step 3: run the Screenshots plan once (about 36 minutes: `scripts/ui-test.sh Screenshots`) and send the zip to the design chat, together with the unreviewed DSH1 images. Step 4: design-chat review. Step 5: List detail category complete. Deferred: the Wrapped pill's 22% cocoa tint. Not in this package: blind co-owner wording (B-3), "Purchases on this list" (B-2), Item detail (spec 03).

## PROGRAM.md section 9 (one line)

POLISH1 done 2026-12-05 (unpushed, `feat/polish-dsh1-lst1`, 6 commits): Dashboard and List detail polish list implemented (shared full-error state, bought-colour legend, gift icon, archive and rule 8 copy, glyphs, 56pt round-button cap, avatar and gallery layout, meta separator, neutral chip border, grouped cost entry with inline errors, named "Record anyway" variant); unit tests green, verify OK, targeted UI classes green, Screenshots plan not yet run so no item has been looked at by eye.
