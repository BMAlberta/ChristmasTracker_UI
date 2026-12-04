//
//  ListDetailActionsFixtures.swift
//  ChristmasTrackerTests
//
//  Story LST1-2: shared capability sets for the flag-logic tests. Personas come from
//  MockListData (which mirrors Docs/privacy-matrix.md); `caps` builds one-off sets.
//

import Foundation
@testable import ChristmasTracker

nonisolated enum ListDetailActionsFixtures {

    /// Capabilities with every flag false unless named.
    static func caps(
        isRecipient: Bool = false,
        canSeeGiftActivity: Bool = false,
        canPurchase: Bool = false,
        canAddOffList: Bool = false,
        canSeeOffList: Bool = false,
        canCreateItem: Bool = false,
        canSeeMembers: Bool = false,
        canEditList: Bool = false,
        canDeleteList: Bool = false,
        canManageMembers: Bool = false,
        canSetCoOwner: Bool = false,
        canLeaveList: Bool = false
    ) -> ListCapabilities {
        ListCapabilities(
            isRecipient: isRecipient,
            canSeeGiftActivity: canSeeGiftActivity,
            canPurchase: canPurchase,
            canAddOffList: canAddOffList,
            canSeeOffList: canSeeOffList,
            canCreateItem: canCreateItem,
            canSeeMembers: canSeeMembers,
            canEditList: canEditList,
            canDeleteList: canDeleteList,
            canManageMembers: canManageMembers,
            canSetCoOwner: canSetCoOwner,
            canLeaveList: canLeaveList
        )
    }

    /// Every flag true, including isRecipient: a recipient who is also the owner.
    static let recipientOwnerAllTrue = caps(
        isRecipient: true, canSeeGiftActivity: true, canPurchase: true,
        canAddOffList: true, canSeeOffList: true, canCreateItem: true,
        canSeeMembers: true, canEditList: true, canDeleteList: true,
        canManageMembers: true, canSetCoOwner: true, canLeaveList: true
    )

    /// Blind owner of a self list (privacy matrix: selfListOwner).
    static let blindOwner = MockListData.blindOwnerCapabilities
    /// Blind co-owner of someone's self list (selfListCoOwner).
    static let blindCoOwner = MockListData.blindCoOwnerCapabilities
    /// Owner of a child list (sighted shopper who manages the list).
    static let sightedOwner = MockListData.ownerCapabilities
    /// MEMBER-role member: sighted, may add off-list items.
    static let sightedMember = MockListData.memberCapabilities
    /// VIEWER-role member.
    static let viewer = MockListData.viewerMemberCapabilities
    /// Sighted shopper with no off-list ability and no management.
    static let sightedShopper = caps(
        canSeeGiftActivity: true, canPurchase: true, canSeeOffList: true,
        canCreateItem: true, canSeeMembers: true
    )

    static func person(_ id: String) -> ListPerson {
        ListPerson(id: id, displayName: "Person \(id)")
    }

    static func giftList(
        capabilities: ListCapabilities,
        owner: ListPerson = person("owner-1"),
        recipient: ListPerson = person("recipient-1"),
        coOwner: ListPerson? = nil
    ) -> GiftList {
        GiftList(
            id: "list-1",
            name: "Fake Family List",
            theme: nil,
            year: 2026,
            visibility: .private,
            status: .active,
            recipient: recipient,
            owner: owner,
            coOwner: coOwner,
            myRole: .member,
            capabilities: capabilities,
            memberCount: 0,
            itemCount: nil,
            purchasedCount: nil,
            createdAt: Date(timeIntervalSince1970: 1_767_600_000),
            updatedAt: Date(timeIntervalSince1970: 1_767_686_400)
        )
    }
}
