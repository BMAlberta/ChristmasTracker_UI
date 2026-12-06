# Handoff: iOS to Brian
Date: 2026-12-04
Package: PROGRAM-ios refresh after LST1, ui-test-save-password and ui-test-speed-b (no code changed)
Contract version: backend commit c3f19fb (`c3f19fbf5d9877bf110dc7542695e551ac306cb8`), decisions revision 51, spec sha256 `da7031872952` (read from `mobile-ui/contract/VERSION` on disk, matches `PROGRAM.md` section 9)
Contract changed: no
What the receiving chat must do: nothing.
Issues resolved (client issue numbers): none
Open questions for Brian:
1. UN1 is parked (see PROGRAM-ios.md, Parked). On revisit, write a fresh, smaller package on current `main` instead of merging `feat/un1-unavailable`: LST1-1 already put `quantityPurchasedByMe` on `ListItem`, and main is at revision 51, so the branch's model change and its two contract sync commits are redundant. Keep the branch.
2. Merge hashes recorded as reported: LST1 `a26b7e9` (PR #57), save-password `af94ad6` (PR #58), speed B `2693aac` (PR #59), speed A `cf396b6` (PR #56).
3. The design chat is writing the polish package prompt (Dashboard A1 to A5, List detail B1 to B13). Then one light-only Screenshots run and design review.
Track file: `PROGRAM-ios.md` was replaced on disk (folder above the repos) on 2026-12-04. Refresh the Project mirror.
Append to history: for Brian to append to `PROGRAM-history.md` (block below)
PROGRAM.md change proposed: section 10, replace the iOS design refresh row (text below). Nothing else.

## Append to history (newest first, under a 2026-12-04 heading)

```
### iOS, rolled off the track file on 2026-12-04
- #51 and #47 UT2 E2E lane (about 2026-11-29): E2E lane for the UI tests against a local API instance.
- #50 UT1a audit of the UI test foundation (identifiers, mock data, UI target, agent run) (about 2026-11-29).
- #49 UT0b PARALLEL switch added to `test.sh`, serial kept as the default because parallel was slower and failing (about 2026-11-29).
- #48 UT0 scripts and branch rule pointed at `main`; serial unit tests diagnosed (2026-11-29).
- UN1 (Unavailable display, P27): built 2026-11-21 on `feat/un1-unavailable` (7 commits, never pushed); parked 2026-12-04 by Brian until the design refresh is done. Superseded in part by LST1-1 (see PROGRAM-ios.md, Parked).
```

## PROGRAM.md change proposed (section 10, row "iOS design refresh")

Current: `In progress | Dashboard category merged Nov 30 to Dec 1; list detail (LST1) in flight`

Proposed: `In progress | Dashboard category merged Nov 30 to Dec 1 (#52 to #55); list detail LST1 merged Dec 4 (#57); polish package, one Screenshots run and design review next; UI test speed A, save-password and speed B merged (#56, #58, #59)`

Section 9 needs no change: the iOS synced row (revision 51, `c3f19fb`, `da7031872952`) still matches `contract/VERSION`.
