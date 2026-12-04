# LST1-7 Gate 1 addendum: List actions sheet, Members sheet, Archive and Leave confirmations

Parent: `Docs/reports/LST1-gate1.md` (D5, D6, D10, D11). Full pipeline (capability-flag-driven UI, destructive actions). Spec 02 sections 6 and 9, design language sections on sheets (28pt top radius, grab bar, content on `bg`) and destructive actions ("cranberry fill only inside the destructive sheet; otherwise destructive actions are plain text rows in cranberry"; destructive sheets "spell out the consequences in plain words and name the thing being deleted"). Replaces the temporary `ListDetailMenuSheet` and the inline members presentation from LST1-6c. Reuses the existing handlers (`listService.deleteList`, `leaveList`, `removeMember`, `removeCoOwner`, `AddMemberView`, `EditListView`) and `ListDetailActions` / `ListMembersSheetRules` (LST1-2).

## Decisions carried in (Brian, 2026-12-01 and later)

- D5: archived lists hide Archive; no restore exists. D6: Leave is shown from `canLeaveList`, viewers included. D10: keep per-member Remove and the Remove co-owner button in Edit list as well as in the Members sheet. D11: no "Purchases on this list" row.
- Open items from the 6c Gate 2: the archive confirmation must name the list and say it cannot be restored (the current copy says items and purchases can still be recorded, which is wrong under D5); a remove or leave failure inside the open members sheet must be visible (the banner inside the sheet exists; it needs a runtime test); the members sheet has its own Leave button, a second path to the same handler: consolidate (the Members sheet drops it; Leave lives in the List actions sheet).

## Pure interfaces (new; unit-tested first)

```swift
// Features/Lists/ViewState/ListMembersSheetContent.swift
nonisolated struct ListMembersSheetContent: Equatable, Sendable {
    init(detail: ListDetail, currentUserID: String?)
    let title: String                  // "Members"
    let subtitle: String               // detail.name
    let rows: [Row]                    // owner row, then co-owner row (if any), then members (roster order, accepted members only as the existing roster state decides)
    let ownerOnlyNote: String?         // "Only the owner can remove a co-owner." when ListMembersSheetRules.showsOwnerOnlyNote
    let showsAddMember: Bool           // ListMembersSheetRules.showsAddMember ("Add a member" primary)
    struct Row: Equatable, Sendable, Identifiable {
        let id: String                 // person id
        let name: String
        let initial: String            // uppercased first letter, "?" fallback
        let roleLabel: String          // "Owner", "Co-owner", "Member"
        let remove: Remove?            // nil when no Remove button for this row
    }
    struct Remove: Equatable, Sendable {
        enum Kind: Equatable, Sendable { case coOwner, member }
        let kind: Kind
        let accessibilityLabel: String // coOwner: "Remove NAME as co-owner"; member: "Remove NAME"
    }
}

// Features/Lists/ViewState/ListDestructiveCopy.swift
nonisolated struct ListDestructiveCopy: Equatable, Sendable {
    let title: String, message: String, confirmTitle: String, cancelTitle: String
    static func archive(listName: String) -> ListDestructiveCopy
    static func leave(listName: String) -> ListDestructiveCopy
}
```

Rules:
1. Members sheet rows use only flags and ids, never `myRole`: owner row from `detail.owner`, co-owner row from `detail.coOwner`, members from `detail.members` (nil roster means no member rows; the sheet is only offered when `ListMembersSheetRules.isAvailable`). A `Remove` with kind `.coOwner` exists only when `ListMembersSheetRules.showsRemoveCoOwner`. A `Remove` with kind `.member` exists on member rows only when `canManageMembers`. The owner and the current user never get a Remove. `ownerOnlyNote` is non-nil exactly when `showsOwnerOnlyNote`. Viewers (no `canSeeMembers`) are never offered the sheet (`ListDetailActions.canOpenMembers`).
2. Archive copy: title names the list ("Archive LISTNAME?"); the message says in plain words that the list becomes read-only for everyone, cannot be restored, and that what is already on it stays; confirm title "Archive list"; cancel "Cancel". Leave copy: title "Leave LISTNAME?"; message says you will lose access and can only get back in if someone adds you again; confirm "Leave list"; cancel "Cancel". The copy never contains a purchase hint beyond what is stated and never says items can still be added or bought. Exact wording is a default pending the design chat (flag it in the report).
3. All types are `nonisolated`, `Sendable`, Equatable, no force unwraps, no `myRole`.

## Views and wiring (implementer, after the pure tests are green)

- `ListActionsSheet` replaces `ListDetailMenuSheet`: title "List actions", rows only from `actions.menuRows` in order (Edit list, Members, Archive list, Leave list), Edit and Members as normal rows with their icons, Archive and Leave as plain cranberry text rows (design language: destructive actions elsewhere are plain text rows in cranberry), 44pt targets, sheet styling per the design language (28pt top radius via `AppRadius.sheet`, grab bar, content on `bg`), identifiers `menu.edit`, `menu.members`, `menu.archive`, `menu.leave`.
- `DestructiveConfirmationSheet` (reuse or extend the existing destructive component in `DesignSystem/Components/DestructiveAction.swift` if it fits): a sheet, not a dialog, with the title, message, a cranberry-filled confirm button (the only place cranberry fill is allowed), and a plain Cancel; identifiers `menu.archive.confirm`, `menu.archive.cancel`, `menu.leave.confirm`, `menu.leave.cancel`. Archive and Leave run the existing handlers; archive dismisses the screen on success as today; failures show in the screen's action banner (also reachable inside any open sheet). Confirmation hands over from the actions sheet through the existing single sheet enum (add cases), never by presenting a second sheet from a sheet.
- `ListMembersSheet` (spec 9): title "Members", subtitle the list title, a card of rows (avatar in the person's hue, name, role), per-row Remove button where `remove != nil` with its accessibility label (existing confirmations for remove member and remove co-owner stay), the owner-only note, primary "Add a member" (existing `AddMemberView`), secondary "Close", the action banner inside the sheet, identifiers `members.row.<personId>`, `members.remove`, `members.add`, `members.close`, `members.actionBanner`. No Leave button in this sheet.
- Update the existing tests that pin the old copy (`ListArchiveConfirmationTests`, scan tests naming the old confirmation text) honestly; list every edit.

## UI tests (mock lane, `--only`, in Full)

Owner opens the List actions sheet and sees exactly Edit list, Members, Archive list (no Leave if `canLeaveList` is false); member sees Members and Leave; viewer sees Leave only; archived list has no Archive row. Archive: confirmation sheet shows the list name and "can't be restored" (assert the title and message text), Cancel changes nothing, Confirm archives and returns to the Dashboard. Leave: confirmation names the list, confirm leaves. Members sheet: owner sees Remove on the co-owner row and "Add a member"; a co-owner sees the owner-only note and no Remove; Close dismisses. Remove co-owner end to end with its confirmation. A failed remove (add a fixture or use an existing failing hook; disclose any fixture-count pin change) shows the banner inside the open sheet. Run per class with `--only`, then Smoke; the Dashboard or Full plan at most once at hand-back; no Screenshots plan. Known red: `DashboardDensityUITests/testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity`, `DashboardStateUITests/testDSH11_loading_skeletonThenContent`; known-flaky new: the "Save Password?" first-tap failure (backlog B-5).

## Out of scope

The record-purchase sheet and toast (LST1-8), fixtures beyond what these tests need and the full UI matrix (LST1-9), the Edit list form (Forms spec), any visual screenshot (the Screenshots plan runs once when the list detail category is complete).
