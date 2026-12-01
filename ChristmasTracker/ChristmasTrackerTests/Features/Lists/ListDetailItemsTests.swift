//
//  ListDetailItemsTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-3: grouping, sort, pills and counts for the list detail item logic.
//

import Testing
@testable import ChristmasTracker

@Suite("ListDetailItems")
struct ListDetailItemsTests {

    private typealias Fx = ListDetailActionsFixtures

    private func build(_ items: [ListItem], caps: ListCapabilities = Fx.sightedShopper, status: ListStatus = .active) -> ListDetailItems {
        ListDetailItems(items: items, capabilities: caps, status: status)
    }

    private func ids(_ group: ListDetailGroup?) -> [String] {
        group?.rows.map(\.id) ?? []
    }

    private func group(_ kind: ListDetailGroupKind, in result: ListDetailItems) -> ListDetailGroup? {
        result.groups.first { $0.kind == kind }
    }

    // MARK: Grouping

    @Test("Sighted groups: open, bought, surprises in order, empty omitted")
    func sightedGrouping() {
        let result = build([
            ItemFixtures.item(id: "a", status: .available),
            ItemFixtures.item(id: "p", quantity: 3, status: .partial, quantityPurchased: 1),
            ItemFixtures.item(id: "b", status: .purchased),
            ItemFixtures.item(id: "w", status: .wrapped),
            ItemFixtures.item(id: "g", status: .gifted),
            ItemFixtures.item(id: "s", status: .purchased, offList: true)
        ])
        #expect(result.groups.map(\.kind) == [.open, .bought, .surprises])
        #expect(Set(ids(group(.open, in: result))) == ["a", "p"])
        #expect(Set(ids(group(.bought, in: result))) == ["b", "w", "g"])
        #expect(ids(group(.surprises, in: result)) == ["s"])
    }

    @Test("Empty groups are omitted")
    func emptyGroupsOmitted() {
        let result = build([ItemFixtures.item(id: "a")])
        #expect(result.groups.map(\.kind) == [.open])
        #expect(!result.isEmpty)
    }

    @Test("Empty list")
    func emptyList() {
        let sighted = build([])
        #expect(sighted.isEmpty)
        #expect(sighted.groups.isEmpty)
        #expect(sighted.counts?.total == 0)
        #expect(sighted.counts?.topOpen == nil)
        let blind = build([], caps: Fx.blindOwner)
        #expect(blind.isEmpty)
        #expect(blind.counts == nil)
    }

    @Test("Hidden off-list item is dropped without canSeeOffList")
    func hiddenOffListDropped() {
        let caps = Fx.caps(canSeeGiftActivity: true, canPurchase: true)
        let result = build([
            ItemFixtures.item(id: "a"),
            ItemFixtures.item(id: "s", offList: true)
        ], caps: caps)
        #expect(result.groups.flatMap(\.rows).map(\.id) == ["a"])
        #expect(result.counts?.total == 1)
    }

    // MARK: Blind kinds

    @Test("Blind kinds are flat with no pills, counts or Buy, even with purchased statuses")
    func blindKinds() {
        let kinds: [ListCapabilities] = [Fx.blindOwner, Fx.blindCoOwner, Fx.viewer, Fx.recipientOwnerAllTrue]
        for caps in kinds {
            let result = build([
                ItemFixtures.item(id: "a", status: .purchased, quantityPurchasedByMe: 1),
                ItemFixtures.item(id: "b", quantity: 2, status: .partial, quantityPurchased: 1),
                ItemFixtures.item(id: "s", status: .wrapped, offList: true)
            ], caps: caps)
            #expect(result.counts == nil)
            #expect(result.groups.map(\.kind) == [.flat])
            for row in result.groups.flatMap(\.rows) {
                #expect(row.pills.isEmpty)
                #expect(!row.dimsName)
                #expect(!row.showsBuy)
            }
        }
    }

    @Test("Blind kind without canSeeOffList drops off-list items")
    func blindDropsOffList() {
        let result = build([
            ItemFixtures.item(id: "a"),
            ItemFixtures.item(id: "s", offList: true)
        ], caps: Fx.caps(canCreateItem: true))
        #expect(result.groups.flatMap(\.rows).map(\.id) == ["a"])
    }

    // MARK: Sort

    @Test("Sort: priority ascending, then name case-insensitive, then id")
    func sortOrder() {
        let result = build([
            ItemFixtures.item(id: "4", name: "banana", priority: 2),
            ItemFixtures.item(id: "3", name: "Apple", priority: 2),
            ItemFixtures.item(id: "2", name: "apple", priority: 2),
            ItemFixtures.item(id: "1", name: "Zed", priority: 1),
            ItemFixtures.item(id: "5", name: "Aaa", priority: 9)
        ])
        #expect(ids(group(.open, in: result)) == ["1", "2", "3", "4", "5"])
    }

    @Test("Blind flat group is sorted the same way")
    func blindSort() {
        let result = build([
            ItemFixtures.item(id: "b", name: "B", priority: 5),
            ItemFixtures.item(id: "a", name: "A", priority: 5),
            ItemFixtures.item(id: "c", name: "C", priority: 1)
        ], caps: Fx.blindOwner)
        #expect(ids(group(.flat, in: result)) == ["c", "a", "b"])
    }

    // MARK: Pills

    @Test("Partial pill fallback chain")
    func partialPill() {
        let viaPurchased = build([ItemFixtures.item(quantity: 3, status: .partial, totalQuantityPurchased: 2, quantityPurchased: 1)])
        #expect(viaPurchased.groups.first?.rows.first?.pills == [.partial(bought: 1, of: 3)])
        let viaTotal = build([ItemFixtures.item(quantity: 3, status: .partial, totalQuantityPurchased: 2)])
        #expect(viaTotal.groups.first?.rows.first?.pills == [.partial(bought: 2, of: 3)])
        let viaNone = build([ItemFixtures.item(quantity: 3, status: .partial)])
        #expect(viaNone.groups.first?.rows.first?.pills == [.partial(bought: 0, of: 3)])
    }

    @Test("Purchased pill depends on quantityPurchasedByMe, nil is 0")
    func purchasedPill() {
        let mine = build([ItemFixtures.item(status: .purchased, quantityPurchasedByMe: 1)]).groups.first?.rows.first
        #expect(mine?.pills == [.boughtByYou])
        #expect(mine?.dimsName == false)
        let others = build([ItemFixtures.item(status: .purchased, quantityPurchasedByMe: 0)]).groups.first?.rows.first
        #expect(others?.pills == [.alreadyBought])
        #expect(others?.dimsName == true)
        let unknown = build([ItemFixtures.item(status: .purchased)]).groups.first?.rows.first
        #expect(unknown?.pills == [.alreadyBought])
        #expect(unknown?.dimsName == true)
    }

    @Test("Wrapped, gifted and available pills")
    func otherPills() {
        let wrapped = build([ItemFixtures.item(status: .wrapped)]).groups.first?.rows.first
        #expect(wrapped?.pills == [.wrapped])
        #expect(wrapped?.dimsName == false)
        let gifted = build([ItemFixtures.item(status: .gifted)]).groups.first?.rows.first
        #expect(gifted?.pills == [.gifted])
        let available = build([ItemFixtures.item(status: .available)]).groups.first?.rows.first
        #expect(available?.pills == [])
        #expect(available?.dimsName == false)
    }

    @Test("Surprise pill comes first, then the state pill")
    func surprisePill() {
        let row = build([ItemFixtures.item(status: .wrapped, offList: true)]).groups.first?.rows.first
        #expect(row?.pills == [.surprise, .wrapped])
        let plain = build([ItemFixtures.item(status: .available, offList: true)]).groups.first?.rows.first
        #expect(plain?.pills == [.surprise])
    }

    @Test("Pill text")
    func pillText() {
        #expect(ListItemPill.partial(bought: 2, of: 3).text == "2 of 3 bought")
        #expect(ListItemPill.boughtByYou.text == "Bought by you")
        #expect(ListItemPill.alreadyBought.text == "Already bought")
        #expect(ListItemPill.surprise.text == "Surprise")
        #expect(ListItemPill.wrapped.text == "Wrapped")
        #expect(ListItemPill.gifted.text == "Gifted")
    }

    // MARK: Buy

    @Test("showsBuy follows ListDetailActions")
    func showsBuy() {
        let result = build([
            ItemFixtures.item(id: "a", status: .available),
            ItemFixtures.item(id: "b", status: .purchased)
        ])
        let rows = result.groups.flatMap(\.rows)
        #expect(rows.first { $0.id == "a" }?.showsBuy == true)
        #expect(rows.first { $0.id == "b" }?.showsBuy == false)
        let archived = build([ItemFixtures.item(id: "a")], status: .archived)
        #expect(archived.groups.flatMap(\.rows).first?.showsBuy == false)
    }

    // MARK: Counts

    @Test("Counts include surprises")
    func counts() {
        let result = build([
            ItemFixtures.item(id: "a", status: .available),
            ItemFixtures.item(id: "b", status: .purchased, quantityPurchasedByMe: 1),
            ItemFixtures.item(id: "c", status: .gifted, quantityPurchasedByMe: 2),
            ItemFixtures.item(id: "d", status: .wrapped),
            ItemFixtures.item(id: "s", status: .purchased, offList: true, quantityPurchasedByMe: 1),
            ItemFixtures.item(id: "e", quantity: 2, status: .partial, quantityPurchased: 1, quantityPurchasedByMe: 1)
        ])
        #expect(result.counts?.total == 6)
        #expect(result.counts?.bought == 4)
        #expect(result.counts?.open == 2)
        #expect(result.counts?.boughtByYou == 3)
    }

    @Test("boughtByYou never exceeds bought")
    func boughtByYouBounded() {
        let result = build([
            ItemFixtures.item(id: "a", status: .available, quantityPurchasedByMe: 1),
            ItemFixtures.item(id: "b", status: .purchased, quantityPurchasedByMe: 1)
        ])
        #expect(result.counts?.boughtByYou == 1)
        #expect((result.counts?.boughtByYou ?? 0) <= (result.counts?.bought ?? 0))
    }

    @Test("topOpen is the highest-priority open item, ignoring bought ones, surprises included")
    func topOpen() {
        let result = build([
            ItemFixtures.item(id: "bought", name: "A", priority: 1, status: .purchased),
            ItemFixtures.item(id: "x", name: "Y", priority: 3),
            ItemFixtures.item(id: "y", name: "X", priority: 3),
            ItemFixtures.item(id: "s", name: "Z", priority: 2, offList: true)
        ])
        #expect(result.counts?.topOpen?.id == "s")
        let tie = build([
            ItemFixtures.item(id: "x", name: "Y", priority: 3),
            ItemFixtures.item(id: "y", name: "X", priority: 3)
        ])
        #expect(tie.counts?.topOpen?.id == "y")
        let none = build([ItemFixtures.item(status: .purchased)])
        #expect(none.counts?.topOpen == nil)
    }

    // MARK: Priority

    @Test("Priority map boundaries")
    func priorityMap() {
        #expect(ListItemPriority(apiValue: -1) == .high)
        #expect(ListItemPriority(apiValue: 0) == .high)
        #expect(ListItemPriority(apiValue: 1) == .high)
        #expect(ListItemPriority(apiValue: 3) == .high)
        #expect(ListItemPriority(apiValue: 4) == .medium)
        #expect(ListItemPriority(apiValue: 6) == .medium)
        #expect(ListItemPriority(apiValue: 7) == .low)
        #expect(ListItemPriority(apiValue: 10) == .low)
        #expect(ListItemPriority(apiValue: 11) == .low)
    }

    @Test("Priority words and bars")
    func priorityWords() {
        #expect(ListItemPriority.high.word == "High")
        #expect(ListItemPriority.medium.word == "Medium")
        #expect(ListItemPriority.low.word == "Low")
        #expect(ListItemPriority.high.barCount == 3)
        #expect(ListItemPriority.medium.barCount == 2)
        #expect(ListItemPriority.low.barCount == 1)
    }

    // MARK: Coverage additions

    @Test("An open surprise counts in total and open")
    func openSurpriseCounts() {
        let result = build([
            ItemFixtures.item(id: "a"),
            ItemFixtures.item(id: "s", offList: true)
        ])
        #expect(result.counts?.total == 2)
        #expect(result.counts?.open == 2)
        #expect(result.counts?.bought == 0)
    }

    @Test("boughtByYou ignores nil and zero quantityPurchasedByMe")
    func boughtByYouIgnoresNilAndZero() {
        let result = build([
            ItemFixtures.item(id: "n", status: .purchased),
            ItemFixtures.item(id: "w", status: .wrapped),
            ItemFixtures.item(id: "s", status: .purchased, offList: true, quantityPurchasedByMe: 0),
            ItemFixtures.item(id: "y", status: .gifted, quantityPurchasedByMe: 1)
        ])
        #expect(result.counts?.bought == 4)
        #expect(result.counts?.boughtByYou == 1)
    }

    @Test("Sort uses the raw api value inside one bucket")
    func sortRawValueInBucket() {
        let result = build([
            ItemFixtures.item(id: "six", name: "A", priority: 6),
            ItemFixtures.item(id: "four", name: "Z", priority: 4)
        ])
        #expect(ids(group(.open, in: result)) == ["four", "six"])
    }

    @Test("Sort applies inside the bought and surprises groups")
    func sortInBoughtAndSurprises() {
        let result = build([
            ItemFixtures.item(id: "b2", name: "B", priority: 5, status: .purchased),
            ItemFixtures.item(id: "b1", name: "A", priority: 5, status: .gifted),
            ItemFixtures.item(id: "b0", name: "Z", priority: 1, status: .wrapped),
            ItemFixtures.item(id: "s2", name: "B", priority: 2, offList: true),
            ItemFixtures.item(id: "s1", name: "A", priority: 2, status: .purchased, offList: true),
            ItemFixtures.item(id: "s0", name: "Z", priority: 1, offList: true)
        ])
        #expect(ids(group(.bought, in: result)) == ["b0", "b1", "b2"])
        #expect(ids(group(.surprises, in: result)) == ["s0", "s1", "s2"])
    }

    @Test("Partial surprise has surprise then partial pill and does not dim")
    func partialSurprise() {
        let row = build([ItemFixtures.item(quantity: 3, status: .partial, offList: true, quantityPurchased: 1)])
            .groups.first?.rows.first
        #expect(row?.pills == [.surprise, .partial(bought: 1, of: 3)])
        #expect(row?.dimsName == false)
    }

    @Test("Purchased surprise bought by someone else dims the name")
    func purchasedSurpriseDims() {
        let row = build([ItemFixtures.item(status: .purchased, offList: true, quantityPurchasedByMe: 0)])
            .groups.first?.rows.first
        #expect(row?.pills == [.surprise, .alreadyBought])
        #expect(row?.dimsName == true)
    }

    @Test("showsBuy for a surprise row follows ListDetailActions")
    func surpriseShowsBuy() {
        let actions = ListDetailActions(capabilities: Fx.sightedShopper, status: .active)
        let result = build([
            ItemFixtures.item(id: "open", offList: true),
            ItemFixtures.item(id: "done", status: .purchased, offList: true)
        ])
        let rows = result.groups.flatMap(\.rows)
        for row in rows {
            #expect(row.showsBuy == actions.showsBuy(itemStatus: row.item.status))
        }
        #expect(rows.first { $0.id == "open" }?.showsBuy == true)
        #expect(rows.first { $0.id == "done" }?.showsBuy == false)
    }

    @Test("Blind kinds keep visible off-list items flat and drop hidden ones")
    func blindKindsOffList() {
        let kinds: [(String, (Bool) -> ListCapabilities)] = [
            ("recipient", { Fx.caps(isRecipient: true, canSeeOffList: $0, canCreateItem: true) }),
            ("blindContributor", { Fx.caps(canSeeOffList: $0, canCreateItem: true) }),
            ("viewer", { Fx.caps(canSeeOffList: $0) })
        ]
        for (name, make) in kinds {
            let items = [
                ItemFixtures.item(id: "a", name: "A", status: .purchased),
                ItemFixtures.item(id: "s", name: "B", status: .wrapped, offList: true)
            ]
            let seen = build(items, caps: make(true))
            #expect(seen.groups.map(\.kind) == [.flat], "\(name)")
            #expect(seen.groups.flatMap(\.rows).map(\.id) == ["a", "s"], "\(name)")
            #expect(seen.groups.flatMap(\.rows).allSatisfy { $0.pills.isEmpty }, "\(name)")
            #expect(seen.counts == nil, "\(name)")

            let hidden = build(items, caps: make(false))
            #expect(hidden.groups.flatMap(\.rows).map(\.id) == ["a"], "\(name)")
            #expect(hidden.counts == nil, "\(name)")
        }
    }

    @Test("showsBuy for partial, wrapped, gifted and without canPurchase")
    func showsBuyByStatus() {
        let result = build([
            ItemFixtures.item(id: "p", quantity: 2, status: .partial, quantityPurchased: 1),
            ItemFixtures.item(id: "w", status: .wrapped),
            ItemFixtures.item(id: "g", status: .gifted)
        ])
        let rows = result.groups.flatMap(\.rows)
        #expect(rows.first { $0.id == "p" }?.showsBuy == true)
        #expect(rows.first { $0.id == "w" }?.showsBuy == false)
        #expect(rows.first { $0.id == "g" }?.showsBuy == false)

        let noBuy = build([ItemFixtures.item(id: "a"), ItemFixtures.item(id: "p", quantity: 2, status: .partial)],
                          caps: Fx.caps(canSeeGiftActivity: true, canSeeOffList: true))
        #expect(noBuy.groups.flatMap(\.rows).allSatisfy { !$0.showsBuy })
    }

    @Test("Row carries the mapped priority")
    func rowPriority() {
        let row = build([ItemFixtures.item(priority: 8)]).groups.first?.rows.first
        #expect(row?.priority == .low)
    }
}
