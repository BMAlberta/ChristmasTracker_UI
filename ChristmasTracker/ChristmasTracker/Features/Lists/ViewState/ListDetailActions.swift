//
//  ListDetailActions.swift
//  ChristmasTracker
//
//  Pure flag logic for the list detail screen: which layout, which plus action, which
//  menu rows, when the Buy button shows. Visibility comes from ListCapabilities and the
//  list status only.
//

import Foundation

// MARK: - View kind

nonisolated enum ListDetailViewKind: Equatable, Sendable {
    /// Can see gift activity and is not the recipient.
    case sighted
    /// The recipient (an owner viewing their own list included): blind, flat list.
    case recipient
    /// Blind, not the recipient, but can create items or edit the list.
    case blindContributor
    /// Blind, not the recipient, cannot create or edit.
    case viewer

    init(_ capabilities: ListCapabilities) {
        if capabilities.isRecipient {
            self = .recipient
        } else if capabilities.canSeeGiftActivity {
            self = .sighted
        } else if capabilities.canCreateItem || capabilities.canEditList {
            self = .blindContributor
        } else {
            self = .viewer
        }
    }

    var isBlind: Bool {
        self != .sighted
    }
}

// MARK: - Actions

nonisolated enum ListPlusAction: Equatable, Sendable {
    case addItem
    case addSurprise
}

/// Menu order is declaration order.
nonisolated enum ListMenuRow: Equatable, Sendable {
    case editList
    case members
    case archive
    case leave
}

nonisolated struct ListDetailActions: Equatable, Sendable {
    let viewKind: ListDetailViewKind
    /// Nil when hidden.
    let plus: ListPlusAction?
    /// Empty means the menu button is hidden.
    let menuRows: [ListMenuRow]
    let isArchived: Bool

    private let canPurchase: Bool

    init(capabilities: ListCapabilities, status: ListStatus) {
        let archived = status == .archived
        self.isArchived = archived
        self.viewKind = ListDetailViewKind(capabilities)
        self.canPurchase = capabilities.canPurchase
        self.plus = Self.plusAction(capabilities: capabilities, archived: archived)
        self.menuRows = Self.rows(capabilities: capabilities, archived: archived)
    }

    var canOpenMembers: Bool {
        menuRows.contains(.members)
    }

    func showsBuy(itemStatus: ItemStatus) -> Bool {
        guard canPurchase, !isArchived, viewKind == .sighted else { return false }
        return itemStatus == .available || itemStatus == .partial
    }

    private static func plusAction(capabilities: ListCapabilities, archived: Bool) -> ListPlusAction? {
        guard !archived, capabilities.canCreateItem else { return nil }
        // Blind views never mention surprises: only the sighted kind gets the surprise plus.
        if capabilities.canAddOffList && ListDetailViewKind(capabilities) == .sighted {
            return .addSurprise
        }
        return .addItem
    }

    private static func rows(capabilities: ListCapabilities, archived: Bool) -> [ListMenuRow] {
        var rows: [ListMenuRow] = []
        if capabilities.canEditList { rows.append(.editList) }
        if capabilities.canSeeMembers { rows.append(.members) }
        if capabilities.canDeleteList && !archived { rows.append(.archive) }
        if capabilities.canLeaveList { rows.append(.leave) }
        return rows
    }
}

// MARK: - Members sheet rules

nonisolated struct ListMembersSheetRules: Equatable, Sendable {
    let isAvailable: Bool
    let showsRemoveCoOwner: Bool
    let showsOwnerOnlyNote: Bool
    let showsAddMember: Bool

    init(capabilities: ListCapabilities, hasCoOwner: Bool) {
        isAvailable = capabilities.canSeeMembers
        showsRemoveCoOwner = hasCoOwner && capabilities.canSetCoOwner
        showsOwnerOnlyNote = hasCoOwner && capabilities.canManageMembers && !capabilities.canSetCoOwner
        showsAddMember = capabilities.canManageMembers
    }
}

// MARK: - Meta

nonisolated enum ListDetailMeta {
    /// True when the signed-in user is the list's co-owner and not its recipient.
    static func isCoOwner(list: GiftList, currentUserID: String) -> Bool {
        guard !list.capabilities.isRecipient else { return false }
        return list.coOwner?.id == currentUserID
    }
}
