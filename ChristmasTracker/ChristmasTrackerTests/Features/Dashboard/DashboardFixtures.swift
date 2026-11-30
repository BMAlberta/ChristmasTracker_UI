//
//  DashboardFixtures.swift
//  ChristmasTrackerTests
//
//  DSH-2: shared fake-data builders for the dashboard pure-logic tests. Lists are built through
//  ListFixtures.giftList, stats through BudgetFixtures.statsYear. All names and ids are fake.
//  Flags follow the capability model: buyable = canPurchase and not isRecipient; own = isRecipient;
//  following = neither. Roles are never set to anything that matters (myRole is display only).
//

import Foundation
@testable import ChristmasTracker

nonisolated enum DashboardFixtures {

    static let enUS = Locale(identifier: "en_US")
    static let usd = "USD"
    /// The "current" stats year of these tests. Never the real year.
    static let year = 2031

    static func dec(_ text: String) -> Decimal { BudgetFixtures.dec(text) }

    /// A list you can buy on (canPurchase, not isRecipient).
    static func buyable(
        _ id: String,
        person: String = "p-ana",
        name: String = "Ana",
        title: String? = nil,
        items: Int? = 10,
        bought: Int? = 4,
        year: Int = DashboardFixtures.year,
        status: ListStatus = .active
    ) -> GiftList {
        ListFixtures.giftList(
            id: id,
            name: title ?? "\(name)'s Wishes",
            year: year,
            status: status,
            myRole: .member,
            flags: ListFixtures.Flags(canSeeGiftActivity: true, canPurchase: true),
            itemCount: items,
            purchasedCount: bought,
            recipient: ListPerson(id: person, displayName: name)
        )
    }

    /// Your own list (isRecipient). Counts are absent, as the API sends them to a blind recipient.
    static func own(
        _ id: String = "own-1",
        members: Int = 0,
        status: ListStatus = .active,
        year: Int = DashboardFixtures.year
    ) -> GiftList {
        ListFixtures.giftList(
            id: id,
            name: "My Wish List",
            year: year,
            status: status,
            myRole: .owner,
            flags: ListFixtures.Flags(isRecipient: true, canCreateItem: true, canEditList: true),
            memberCount: members,
            recipient: ListPerson(id: "p-me", displayName: "Me Myself")
        )
    }

    /// A list you follow (neither recipient nor purchaser); `coOwner` sets canEditList.
    static func following(
        _ id: String,
        person: String = "p-vic",
        name: String = "Vic",
        coOwner: Bool = false,
        status: ListStatus = .active,
        year: Int = DashboardFixtures.year
    ) -> GiftList {
        ListFixtures.giftList(
            id: id,
            name: "\(name)'s Ideas",
            year: year,
            status: status,
            myRole: .viewer,
            flags: ListFixtures.Flags(canEditList: coOwner),
            recipient: ListPerson(id: person, displayName: name)
        )
    }

    /// An archived list of any kind (flags of a buyable list; status decides).
    static func archived(_ id: String, year: Int = DashboardFixtures.year - 1) -> GiftList {
        buyable(id, person: "p-old", name: "Olga", items: 5, bought: 5, year: year, status: .archived)
    }

    static func person(_ id: String, _ name: String, limit: String, spent: String) -> StatsRecipientBudget {
        BudgetFixtures.statsRecipientBudget(id: id, name: name, budget: limit, spent: spent)
    }

    /// Stats with a budget block; totals are given as text and kept consistent.
    static func stats(
        year: Int = DashboardFixtures.year,
        items: Int = 3,
        total: String? = "1000.00",
        spent: String = "100.00",
        people: [StatsRecipientBudget] = []
    ) -> StatsYear {
        BudgetFixtures.statsYear(
            year: year,
            totalSpent: spent,
            itemsPurchased: items,
            purchaseCount: items,
            budget: total.map { BudgetFixtures.statsBudget(total: $0, spent: spent, recipients: people) }
        )
    }
}
