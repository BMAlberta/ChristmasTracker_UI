//
//  ListDetailEmptyStateTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-6a: empty states (spec 7) for every view kind, archived and viewer included.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("ListDetailEmptyState")
struct ListDetailEmptyStateTests {

    private typealias F = ListDetailScreenContentFixtures

    private func empty(
        _ caps: ListCapabilities, status: ListStatus = .active, items: [ListItem] = []
    ) -> ListDetailEmptyState? {
        F.content(F.detail(caps: caps, status: status, recipientName: "Ann"), items: items).empty
    }

    @Test("Sighted with the add item plus")
    func sightedAddItem() {
        let state = empty(F.sighted)
        #expect(state == ListDetailEmptyState(
            title: "No items yet", message: "Add the first item to Ann's list.",
            buttonTitle: "Add the first item", usesGiftTile: false
        ))
    }

    @Test("Sighted with the surprise plus")
    func sightedSurprise() {
        let state = empty(F.sightedSurprise)
        #expect(state == ListDetailEmptyState(
            title: "No items yet", message: "Add the first item to Ann's list.",
            buttonTitle: "Add a surprise gift", usesGiftTile: false
        ))
    }

    @Test("Blind contributor with plus")
    func blindContributor() {
        let state = empty(F.blindContributor)
        #expect(state == ListDetailEmptyState(
            title: "No items yet", message: "Add the first item to Ann's list.",
            buttonTitle: "Add the first item", usesGiftTile: false
        ))
    }

    @Test("Recipient on their own list")
    func recipient() {
        let state = empty(F.recipient)
        #expect(state == ListDetailEmptyState(
            title: "No items yet", message: "Add things you'd like to receive.",
            buttonTitle: "Add the first item", usesGiftTile: true
        ))
    }

    @Test("Viewer has no plus and no button")
    func viewer() {
        let state = empty(F.viewer)
        #expect(state == ListDetailEmptyState(
            title: "Nothing here yet", message: "Items will show up here when someone adds them.",
            buttonTitle: nil, usesGiftTile: false
        ))
    }

    @Test("Archived sighted list has no button")
    func archivedSighted() {
        let state = empty(F.sighted, status: .archived)
        #expect(state?.title == "Nothing here yet")
        #expect(state?.message == "Items will show up here when someone adds them.")
        #expect(state?.buttonTitle == nil)
    }

    @Test("Archived blind contributor has no button")
    func archivedContributor() {
        let state = empty(F.blindContributor, status: .archived)
        #expect(state?.title == "Nothing here yet")
        #expect(state?.buttonTitle == nil)
    }

    @Test("Sighted without canCreateItem has no button")
    func sightedNoCreate() {
        let caps = ListDetailActionsFixtures.caps(canSeeGiftActivity: true, canPurchase: true)
        let state = empty(caps)
        #expect(state?.title == "Nothing here yet")
        #expect(state?.buttonTitle == nil)
    }

    @Test("Blind contributor who may add off-list items still reads Add the first item")
    func blindContributorOffListButton() {
        let caps = ListDetailActionsFixtures.caps(canAddOffList: true, canCreateItem: true)
        let state = empty(caps)
        #expect(state?.buttonTitle == "Add the first item")
        #expect(state?.message == "Add the first item to Ann's list.")
    }

    @Test("Hidden off-list items only: contributor and viewer stay in the ordinary empty state")
    func hiddenOnlyOrdinary() {
        let hidden = [ItemFixtures.item(offList: true)]
        #expect(empty(F.blindContributor, items: hidden) == empty(F.blindContributor))
        #expect(empty(F.viewer, items: hidden) == empty(F.viewer))
        #expect(empty(F.blindContributor, items: hidden)?.title == "No items yet")
        #expect(empty(F.viewer, items: hidden)?.title == "Nothing here yet")
    }

    @Test("Blind states never mention purchases or surprises")
    func blindWords() {
        let offListContributor = ListDetailActionsFixtures.caps(canAddOffList: true, canCreateItem: true)
        let states = [
            empty(F.recipient), empty(F.blindContributor), empty(F.viewer), empty(offListContributor),
            empty(F.blindContributor, status: .archived)
        ]
        for state in states {
            var parts: [String] = []
            if let title = state?.title { parts.append(title) }
            if let message = state?.message { parts.append(message) }
            if let button = state?.buttonTitle { parts.append(button) }
            let text = parts.joined(separator: " ").lowercased()
            #expect(!text.isEmpty)
            #expect(!text.contains("surprise"))
            #expect(!text.contains("purchase"))
            #expect(!text.contains("bought"))
            #expect(!text.contains("buy"))
        }
    }

    @Test("No empty state when there are visible items")
    func nilWithItems() {
        for caps in [F.sighted, F.recipient, F.blindContributor, F.viewer] {
            #expect(empty(caps, items: [ItemFixtures.item()]) == nil)
        }
    }

    @Test("An off-list item hidden from a blind viewer still leaves the empty state")
    func hiddenItemsStillEmpty() {
        let state = empty(F.recipient, items: [ItemFixtures.item(offList: true)])
        #expect(state?.title == "No items yet")
        #expect(state?.usesGiftTile == true)
    }

    @Test("The gift tile is only for the recipient")
    func giftTileOnlyRecipient() {
        #expect(empty(F.sighted)?.usesGiftTile == false)
        #expect(empty(F.sightedSurprise)?.usesGiftTile == false)
        #expect(empty(F.blindContributor)?.usesGiftTile == false)
        #expect(empty(F.viewer)?.usesGiftTile == false)
    }
}
