# LST1-2: flag logic (view kind, actions, members rules)

Branch `feat/lst1-list-detail`. Full pipeline: test-writer (red), implementer (green), convention-reviewer and acceptance-reviewer (both passed, no blocking findings). Interface: `Docs/reports/LST1-2-gate1.md`. Contract: CONFORMANT, revision 51. No API models or networking.

## What changed

- New `Features/Lists/ViewState/ListDetailActions.swift` (126 lines): `ListDetailViewKind` (sighted, recipient, blindContributor, viewer), `ListPlusAction`, `ListMenuRow`, `ListDetailActions`, `ListMembersSheetRules`, `ListDetailMeta.isCoOwner`. Pure, nonisolated, Sendable, Equatable. Visibility comes only from `ListCapabilities` and `ListStatus`; the file never mentions `myRole` (scan-tested).
- Rules as built: recipient wins first; plus is hidden on archived lists (D5 client rule) or without `canCreateItem`; menu rows in order edit, members, archive (not when archived), leave (`canLeaveList`, viewers included, D6); Buy needs `canPurchase`, a sighted view kind, a non-archived list and an available or partial item; members sheet follows `canSeeMembers`, `canSetCoOwner`, `canManageMembers`.
- Eight new test files under `ChristmasTrackerTests/Features/Lists/` (fixtures, view kind, plus, menu, Buy, members rules, meta, source scan), including sweeps of all 4096 flag combinations whose expected values are restated from the flag bits.

## Commands and raw output

Red (test-writer): `xcodebuild exit status: 65`, 0 passed, 26 compile errors, all "Cannot find ... in scope" for the six new types.

Green, `scripts/test.sh` (run by the orchestrator after Gate 2):

```
--- xcodebuild exit status: 0 ---
--- tests: 6102 passed, 0 failed, 0 skipped ---
```

`scripts/verify.sh` (implementer's pasted summary):

```
=== test-sim-lock.sh: 13 passed, 0 failed ===
=== verify: prohibited frameworks in changed lines ===
=== verify: step timings ===
   0s  derived spec
  10s  build
  15s  configuration check
  99s  unit tests
  25s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  18s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
 181s  total
=== verify: OK ===
```

## Deviations

- `ListDetailActions` keeps a private stored `canPurchase` so `showsBuy` can check the flag; no change to the public interface.
- Test file location: the repo's real test path is `ChristmasTracker/ChristmasTrackerTests/...`.
- The scan test forbids the text `myRole` anywhere in the file, comments included (stricter than code-only).

## Not done or partial

- Accepted trust in the server flag: a non-recipient, non-sighted caller with `canCreateItem` and `canAddOffList` both true gets the surprise plus. The contract gives `canAddOffList` only to members, who are sighted, so the server should never send this. Tightening would mean requiring `viewKind == .sighted` for `.addSurprise` and changing the addendum and the plus sweep together. Not done; revisit if the server ever disagrees.
- No UI wiring (LST1-6 and LST1-7 consume these types). No simulator or screenshot check; no UI in this story.
- The implementer ran only `ListDetailViewKindTests` alone (13 passed); the full unit suite result above covers the rest.
