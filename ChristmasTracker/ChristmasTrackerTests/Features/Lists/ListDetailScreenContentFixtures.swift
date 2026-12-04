//
//  ListDetailScreenContentFixtures.swift
//  ChristmasTrackerTests
//
//  Story LST1-6a: shared builders for the screen content model tests.
//

import Foundation
@testable import ChristmasTracker

nonisolated enum ListDetailScreenContentFixtures {
    typealias Fx = ListDetailActionsFixtures

    static let locale = Locale(identifier: "en_US")

    /// Sighted shopper: sees gift activity, can purchase, can create items (plus is "add item").
    static let sighted = Fx.sightedShopper
    /// Sighted with off-list ability: plus is "add a surprise gift".
    static let sightedSurprise = Fx.caps(
        canSeeGiftActivity: true, canPurchase: true, canAddOffList: true, canSeeOffList: true,
        canCreateItem: true, canSeeMembers: true
    )
    /// Recipient who can add items.
    static let recipient = Fx.caps(isRecipient: true, canCreateItem: true, canSeeMembers: true)
    /// Blind, not the recipient, can create items.
    static let blindContributor = Fx.caps(canCreateItem: true)
    /// Blind viewer: cannot create or edit.
    static let viewer = Fx.caps(canSeeMembers: true)

    static func detail(
        caps: ListCapabilities,
        status: ListStatus = .active,
        year: Int = 2026,
        visibility: ListVisibility = .private,
        recipientName: String = "Ann",
        recipientID: String = "r-1",
        ownerName: String = "Olivia",
        coOwner: ListPerson? = nil,
        theme: String? = nil,
        memberCount: Int = 0
    ) -> ListDetail {
        ListDetail(
            id: "list-1", name: "Fake Family List", theme: theme, year: year,
            visibility: visibility, status: status,
            recipient: ListPerson(id: recipientID, displayName: recipientName),
            owner: ListPerson(id: "owner-1", displayName: ownerName),
            coOwner: coOwner, myRole: .member, capabilities: caps,
            memberCount: memberCount, itemCount: nil, purchasedCount: nil,
            createdAt: Date(timeIntervalSince1970: 1_767_600_000),
            updatedAt: Date(timeIntervalSince1970: 1_767_686_400),
            members: nil
        )
    }

    static func content(
        _ detail: ListDetail,
        items: [ListItem] = [],
        budget: ListDetailBudget? = nil,
        currentUserID: String? = "user-1",
        currentYear: Int = 2026
    ) -> ListDetailScreenContent {
        ListDetailScreenContent(
            detail: detail, items: items, budget: budget, currentUserID: currentUserID,
            currentYear: currentYear, currencyCode: "USD", locale: locale
        )
    }

    /// The row description of the only item of a list seen with `caps`.
    static func description(
        of item: ListItem, caps: ListCapabilities, status: ListStatus = .active
    ) -> ListDetailRowDescription? {
        content(detail(caps: caps, status: status), items: [item]).rowDescriptions[item.id]
    }
}
