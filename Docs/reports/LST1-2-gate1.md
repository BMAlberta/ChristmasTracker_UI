# LST1-2 Gate 1 addendum: flag logic (view kind, actions, members rules)

Parent: `Docs/reports/LST1-gate1.md` (decisions D2, D3, D5, D6, D10). Full pipeline (capability-flag-driven UI). Pure value types, no UI, no networking. Visibility comes from `ListCapabilities` flags and list status only, never from roles (`myRole`).

## Interface (new, in `Features/Lists/ViewState/ListDetailActions.swift`)

```swift
nonisolated enum ListDetailViewKind: Equatable, Sendable {
    case sighted           // can see gift activity, not the recipient: spec "Shopper" and "Member"
    case recipient         // isRecipient (includes an owner viewing their own list, D3): blind, flat YOUR ITEMS
    case blindContributor  // not recipient, cannot see gift activity, can create items or edit the list (e.g. blind co-owner of someone's self list): flat ITEMS
    case viewer            // not recipient, cannot see gift activity, cannot create or edit: flat ITEMS, no actions
    init(_ capabilities: ListCapabilities)
    var isBlind: Bool      // true for everything except .sighted
}

nonisolated enum ListPlusAction: Equatable, Sendable { case addItem, addSurprise }
nonisolated enum ListMenuRow: Equatable, Sendable { case editList, members, archive, leave }  // menu order = this order

nonisolated struct ListDetailActions: Equatable, Sendable {
    init(capabilities: ListCapabilities, status: ListStatus)
    let viewKind: ListDetailViewKind
    let plus: ListPlusAction?          // nil when hidden
    let menuRows: [ListMenuRow]        // empty means the menu button is hidden
    let isArchived: Bool
    func showsBuy(itemStatus: ItemStatus) -> Bool
    var canOpenMembers: Bool           // same as menuRows.contains(.members)
}

nonisolated struct ListMembersSheetRules: Equatable, Sendable {
    init(capabilities: ListCapabilities, hasCoOwner: Bool)
    let isAvailable: Bool              // canSeeMembers
    let showsRemoveCoOwner: Bool       // hasCoOwner && canSetCoOwner
    let showsOwnerOnlyNote: Bool       // hasCoOwner && canManageMembers && !canSetCoOwner
    let showsAddMember: Bool           // canManageMembers
}

nonisolated enum ListDetailMeta {
    /// True when the signed-in user is the list's co-owner and not its recipient.
    static func isCoOwner(list: GiftList, currentUserID: String) -> Bool
}
```

## Rules (acceptance)

1. View kind: `isRecipient` is `.recipient` even if every other flag is set. Else `canSeeGiftActivity` is `.sighted`. Else `canCreateItem || canEditList` is `.blindContributor`, otherwise `.viewer`.
2. Plus: nil when archived (D5, client rule, deviation from L16) or `!canCreateItem`. Else `.addSurprise` when `canAddOffList` (and not `isRecipient`), otherwise `.addItem`. A recipient with `canCreateItem` gets `.addItem` even if `canAddOffList` were true. Tightened in LST1-6a: `.addSurprise` only for the `.sighted` view kind (`canAddOffList && viewKind == .sighted`); blind kinds always get `.addItem`, so a blind view never mentions surprises.
3. Menu rows, in order: `.editList` if `canEditList`; `.members` if `canSeeMembers`; `.archive` if `canDeleteList` and not archived; `.leave` if `canLeaveList` (D6, viewers included). Never a "Purchases on this list" row. A DRAFT list is treated like ACTIVE.
4. `showsBuy(itemStatus:)`: true only when `canPurchase`, list not archived, and status is `.available` or `.partial`. Never for a recipient or blind kinds (their `canPurchase` is false, but the rule does not rely on it: `viewKind == .sighted` is also required).
5. Members sheet rules as the comments above (D10: per-member Remove stays outside this type). No role is read.
6. `isCoOwner`: `list.coOwner?.id == currentUserID` and `!list.capabilities.isRecipient`; an owner or recipient is never a co-owner (D3).
7. All types are `nonisolated`, `Sendable`, Equatable. No force unwraps. No `myRole`.

## Scope

New: `Features/Lists/ViewState/ListDetailActions.swift` (may be split into two files), tests under `ChristmasTrackerTests/Features/Lists/`. No other production files change. No UI wiring (LST1-6 and LST1-7 consume these).
