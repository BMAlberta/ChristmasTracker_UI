//
//  ListDetailRowLayoutTests.swift
//  ChristmasTrackerTests
//
//  LST1-6b: the pure layout decisions of an item row or gallery card (trailing control, where the pill sits,
//  the dimmed name, the Buy label, the meta text beside the priority bars) and of the groups (the flat
//  title, which header carries the item view switch, list or grid).
//

import Foundation
import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("List detail row layout Tests")
struct ListDetailRowLayoutTests {
    typealias Fx = ListDetailScreenContentFixtures

    private func layout(
        _ item: ListItem, caps: ListCapabilities = Fx.sighted, status: ListStatus = .active,
        mode: ListItemViewMode = .detailed
    ) throws -> ListDetailRowLayout {
        let content = Fx.content(Fx.detail(caps: caps, status: status), items: [item])
        let row = try #require(content.groups.flatMap(\.rows).first)
        let description = try #require(content.rowDescriptions[row.id])
        return ListDetailRowLayout(row: row, description: description, mode: mode)
    }

    // MARK: Trailing control

    @Test("An open item the shopper can buy has a Buy button instead of the chevron")
    func buyReplacesChevron() throws {
        let value = try layout(ItemFixtures.item(name: "Lego Set"))
        #expect(value.trailing == .buy)
        #expect(value.buyLabel == "Record purchase of Lego Set")
    }

    @Test("A partly bought item keeps its Buy button")
    func partialKeepsBuy() throws {
        let value = try layout(ItemFixtures.item(quantity: 3, status: .partial, quantityPurchased: 2))
        #expect(value.trailing == .buy)
    }

    @Test("A bought, wrapped or gifted item shows the chevron and no Buy label")
    func boughtShowsChevron() throws {
        for status in [ItemStatus.purchased, .wrapped, .gifted] {
            let value = try layout(ItemFixtures.item(status: status))
            #expect(value.trailing == .chevron, "\(status)")
            #expect(value.buyLabel == nil, "\(status)")
        }
    }

    @Test("Archived, viewer, recipient and blind contributor lists never show Buy")
    func noBuyWhereNotAllowed() throws {
        let item = ItemFixtures.item()
        #expect(try layout(item, status: .archived).trailing == .chevron)
        #expect(try layout(item, caps: Fx.viewer).trailing == .chevron)
        #expect(try layout(item, caps: Fx.recipient).trailing == .chevron)
        #expect(try layout(item, caps: Fx.blindContributor).trailing == .chevron)
        #expect(try layout(item, caps: Fx.viewer).buyLabel == nil)
    }

    @Test("A gallery card has no chevron: a Buy button or nothing")
    func galleryTrailing() throws {
        #expect(try layout(ItemFixtures.item(), mode: .gallery).trailing == .buy)
        #expect(try layout(ItemFixtures.item(status: .purchased), mode: .gallery).trailing == .nothing)
    }

    // MARK: Name

    @Test("Only Already bought dims the name")
    func dimsOnlyAlreadyBought() throws {
        let alreadyBought = try layout(ItemFixtures.item(status: .purchased))
        #expect(alreadyBought.dimsName)
        let byYou = try layout(ItemFixtures.item(status: .purchased, quantityPurchasedByMe: 1))
        #expect(!byYou.dimsName)
        for status in [ItemStatus.available, .partial, .wrapped, .gifted] {
            #expect(try !layout(ItemFixtures.item(status: status)).dimsName, "\(status)")
        }
    }

    // MARK: Pills

    @Test("Blind kinds have no pills")
    func blindNoPills() throws {
        let item = ItemFixtures.item(status: .purchased, quantityPurchasedByMe: 1)
        for caps in [Fx.recipient, Fx.viewer, Fx.blindContributor] {
            let value = try layout(item, caps: caps)
            #expect(value.pills.isEmpty)
            #expect(value.pillPlacement(dynamicTypeSize: .large) == .none)
        }
    }

    @Test("A blind view has no row at all for a surprise")
    func blindHidesSurprises() {
        let item = ItemFixtures.item(offList: true)
        for caps in [Fx.recipient, Fx.viewer, Fx.blindContributor] {
            let content = Fx.content(Fx.detail(caps: caps), items: [item])
            #expect(content.groups.flatMap(\.rows).isEmpty)
        }
    }

    @Test("A surprise comes first, then the state pill")
    func pillOrder() throws {
        let value = try layout(ItemFixtures.item(status: .purchased, offList: true, quantityPurchasedByMe: 1))
        #expect(value.pills == [.surprise, .boughtByYou])
    }

    @Test("An available item has no pill and so no pill placement")
    func availableNoPill() throws {
        let value = try layout(ItemFixtures.item())
        #expect(value.pills.isEmpty)
        #expect(value.pillPlacement(dynamicTypeSize: .large) == .none)
    }

    @Test("Detailed puts the pill under the meta line at every size")
    func detailedPillBelow() throws {
        let value = try layout(ItemFixtures.item(status: .gifted), mode: .detailed)
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge, .accessibility1, .accessibility5] {
            #expect(value.pillPlacement(dynamicTypeSize: size) == .belowMeta, "\(size)")
        }
    }

    @Test("Compact puts the pill on the meta line, and under it at accessibility sizes")
    func compactPill() throws {
        let value = try layout(ItemFixtures.item(status: .gifted), mode: .compact)
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge] {
            #expect(value.pillPlacement(dynamicTypeSize: size) == .onMetaLine, "\(size)")
        }
        for size in [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5] {
            #expect(value.pillPlacement(dynamicTypeSize: size) == .belowMeta, "\(size)")
        }
    }

    @Test("A gallery card puts the pill under the meta line")
    func galleryPill() throws {
        let value = try layout(ItemFixtures.item(status: .gifted), mode: .gallery)
        #expect(value.pillPlacement(dynamicTypeSize: .large) == .belowMeta)
    }

    @Test("Rows drop the thumbnail at accessibility sizes and a gallery card keeps its image tile")
    func thumbnailRule() throws {
        let detailed = try layout(ItemFixtures.item(), mode: .detailed)
        let compact = try layout(ItemFixtures.item(), mode: .compact)
        let gallery = try layout(ItemFixtures.item(), mode: .gallery)
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge] {
            #expect(detailed.showsThumbnail(dynamicTypeSize: size), "\(size)")
            #expect(compact.showsThumbnail(dynamicTypeSize: size), "\(size)")
        }
        for size in [DynamicTypeSize.accessibility1, .accessibility5] {
            #expect(!detailed.showsThumbnail(dynamicTypeSize: size), "\(size)")
            #expect(!compact.showsThumbnail(dynamicTypeSize: size), "\(size)")
            #expect(gallery.showsThumbnail(dynamicTypeSize: size), "\(size)")
        }
    }

    @Test("The Buy button goes under the words at accessibility sizes only, and only when there is one")
    func buyStacking() throws {
        let withBuy = try layout(ItemFixtures.item())
        let without = try layout(ItemFixtures.item(status: .purchased))
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge] {
            #expect(!withBuy.stacksBuy(dynamicTypeSize: size), "\(size)")
        }
        for size in [DynamicTypeSize.accessibility1, .accessibility5] {
            #expect(withBuy.stacksBuy(dynamicTypeSize: size), "\(size)")
            #expect(!without.stacksBuy(dynamicTypeSize: size), "\(size)")
        }
    }

    // MARK: Meta text beside the priority bars

    @Test("The meta text is the price and quantity: the priority word is drawn by the bars")
    func detailText() throws {
        let value = try layout(ItemFixtures.item(price: 45, quantity: 2, priority: 1))
        #expect(value.detailText == "$45.00 · Qty 2")
    }

    @Test("The meta text is nil when there is only a priority word")
    func detailTextNil() throws {
        #expect(try layout(ItemFixtures.item(priority: 5)).detailText == nil)
    }

    @Test("The meta text for each priority drops the right word")
    func detailTextWords() throws {
        #expect(try layout(ItemFixtures.item(price: 10, priority: 5)).detailText == "$10.00")
        #expect(try layout(ItemFixtures.item(quantity: 3, priority: 9)).detailText == "Qty 3")
    }

    @Test("The accessibility label is the content model's, untouched")
    func labelFromModel() throws {
        let item = ItemFixtures.item(name: "Lego Set", price: 45, priority: 1)
        let content = Fx.content(Fx.detail(caps: Fx.sighted), items: [item])
        let row = try #require(content.groups.flatMap(\.rows).first)
        let description = try #require(content.rowDescriptions[row.id])
        let value = ListDetailRowLayout(row: row, description: description, mode: .detailed)
        #expect(value.accessibilityLabel == description.accessibilityLabel)
        #expect(value.accessibilityLabel == "Lego Set. High priority. $45.00. Available.")
    }

    // MARK: Groups

    @Test("The flat group of a recipient is YOUR ITEMS and of every other blind view ITEMS")
    func flatTitles() {
        #expect(ListDetailGroupsLayout.flatTitle(viewKind: .recipient) == "Your items")
        #expect(ListDetailGroupsLayout.flatTitle(viewKind: .viewer) == "Items")
        #expect(ListDetailGroupsLayout.flatTitle(viewKind: .blindContributor) == "Items")
        #expect(ListDetailGroupsLayout.flatTitle(viewKind: .sighted) == "Items")
    }

    @Test("Only the first group header carries the item view switch")
    func switchOnFirst() {
        #expect(ListDetailGroupsLayout.showsViewSwitch(groupIndex: 0))
        #expect(!ListDetailGroupsLayout.showsViewSwitch(groupIndex: 1))
        #expect(!ListDetailGroupsLayout.showsViewSwitch(groupIndex: 2))
    }

    @Test("Gallery is a grid, Detailed and Compact are lists")
    func gridOnlyGallery() {
        #expect(ListDetailGroupsLayout.usesGrid(mode: .gallery))
        #expect(!ListDetailGroupsLayout.usesGrid(mode: .detailed))
        #expect(!ListDetailGroupsLayout.usesGrid(mode: .compact))
    }

    @Test("Compact rows share one card; Detailed rows are cards of their own")
    func compactGrouped() {
        #expect(ListDetailGroupsLayout.groupsRowsInOneCard(mode: .compact))
        #expect(!ListDetailGroupsLayout.groupsRowsInOneCard(mode: .detailed))
        #expect(!ListDetailGroupsLayout.groupsRowsInOneCard(mode: .gallery))
    }

    @Test("A header state for a group has a count for sighted groups and none for the flat group")
    func headerStates() {
        let sighted = ListDetailGroupsLayout.headerState(
            kind: .open, count: 3, hue: .c1, recipientName: "Mia", viewKind: .sighted
        )
        #expect(sighted.count == 3)
        let flat = ListDetailGroupsLayout.headerState(
            kind: .flat, count: 4, hue: .c1, recipientName: "Mia", viewKind: .recipient
        )
        #expect(flat.count == nil)
        #expect(flat.displayText == "YOUR ITEMS")
        let viewer = ListDetailGroupsLayout.headerState(
            kind: .flat, count: 4, hue: .c1, recipientName: "Mia", viewKind: .viewer
        )
        #expect(viewer.displayText == "ITEMS")
        #expect(viewer.identifier == "list.group.items")
    }

    @Test("Priority bars are brand green on the recipient's own list and the person's hue otherwise")
    func barStyle() {
        #expect(ListDetailGroupsLayout.barStyle(isOwnList: true, hue: .c4) == .own)
        #expect(ListDetailGroupsLayout.barStyle(isOwnList: false, hue: .c4) == .person(.c4))
        let own = PriorityBarsState(priority: .high, style: ListDetailGroupsLayout.barStyle(isOwnList: true, hue: .c4))
        #expect(own.filledPair == AvatarTileStyle.own.initialPair)
        #expect(own.emptyPair == AvatarTileStyle.own.tintPair)
        #expect(own.filledPair != PersonHue.c4.pair)
        let person = PriorityBarsState(priority: .high, hue: .c4)
        #expect(person.filledPair == PersonHue.c4.pair)
    }

    @Test("The recipient scenario draws its own-list avatar, so its bars are brand green")
    func recipientIsOwnList() {
        #expect(ListDetailBodyScenario.recipient.content().avatarIsOwnList)
        #expect(!ListDetailBodyScenario.shopper.content().avatarIsOwnList)
    }

    // MARK: Identifier helper

    @Test("The identifier helper appends a suffix after the data id")
    func identifierSuffix() {
        #expect(AccessibilityID.make("list.item", id: "abc") == "list.item.abc")
        #expect(AccessibilityID.make("list.item", id: "abc", suffix: "pill") == "list.item.abc.pill")
        #expect(AccessibilityID.make("list.item", id: "abc", suffix: "buy") == "list.item.abc.buy")
    }
}
