//
//  ListDetailActionsPlusTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-2: the plus action per view kind and for archived lists.
//

import Testing
@testable import ChristmasTracker

@Suite("List detail plus action Tests")
struct ListDetailActionsPlusTests {
    typealias F = ListDetailActionsFixtures

    private func makeSUT(_ capabilities: ListCapabilities, status: ListStatus = .active) -> ListDetailActions {
        ListDetailActions(capabilities: capabilities, status: status)
    }

    @Test("Sighted shopper who can create gets add item")
    func sightedShopperAddItem() {
        #expect(makeSUT(F.sightedShopper).plus == .addItem)
    }

    @Test("Sighted owner without canAddOffList gets add item")
    func sightedOwnerAddItem() {
        #expect(makeSUT(F.sightedOwner).plus == .addItem)
    }

    @Test("Sighted member with canAddOffList gets add surprise")
    func sightedMemberAddSurprise() {
        #expect(makeSUT(F.sightedMember).plus == .addSurprise)
    }

    @Test("Blind owner (recipient) who can create gets add item")
    func recipientAddItem() {
        #expect(makeSUT(F.blindOwner).plus == .addItem)
    }

    @Test("A recipient with canCreateItem gets add item even if canAddOffList were true")
    func recipientWithOffListStillAddItem() {
        #expect(makeSUT(F.recipientOwnerAllTrue).plus == .addItem)
        #expect(makeSUT(F.caps(isRecipient: true, canAddOffList: true, canCreateItem: true)).plus == .addItem)
    }

    @Test("A blind non-recipient with canCreateItem and canAddOffList gets add item, never add surprise")
    func blindContributorWithOffListGetsAddItem() {
        let capabilities = F.caps(canAddOffList: true, canCreateItem: true)
        #expect(makeSUT(capabilities).viewKind == .blindContributor)
        #expect(makeSUT(capabilities).plus == .addItem)
        let withSeeOffList = F.caps(canAddOffList: true, canSeeOffList: true, canCreateItem: true)
        #expect(makeSUT(withSeeOffList).plus == .addItem)
    }

    @Test("Blind co-owner gets add item")
    func blindCoOwnerAddItem() {
        #expect(makeSUT(F.blindCoOwner).plus == .addItem)
    }

    @Test("Viewer has no plus")
    func viewerNoPlus() {
        #expect(makeSUT(F.viewer).plus == nil)
    }

    @Test("No plus without canCreateItem, even with canAddOffList")
    func noCreateNoPlus() {
        #expect(makeSUT(F.caps(canSeeGiftActivity: true, canAddOffList: true)).plus == nil)
    }

    @Test("An archived list hides the plus for every persona")
    func archivedHidesPlus() {
        let all = [F.blindOwner, F.blindCoOwner, F.sightedOwner, F.sightedMember,
                   F.sightedShopper, F.viewer, F.recipientOwnerAllTrue]
        for capabilities in all {
            #expect(makeSUT(capabilities, status: .archived).plus == nil)
        }
    }

    @Test("A draft list behaves like an active list")
    func draftLikeActive() {
        let all = [F.blindOwner, F.blindCoOwner, F.sightedOwner, F.sightedMember,
                   F.sightedShopper, F.viewer, F.recipientOwnerAllTrue]
        for capabilities in all {
            let draft = makeSUT(capabilities, status: .draft)
            let active = makeSUT(capabilities, status: .active)
            #expect(draft.plus == active.plus)
            #expect(draft.menuRows == active.menuRows)
            #expect(draft.isArchived == false)
        }
    }

    @Test("viewKind and isArchived are carried on the actions")
    func viewKindAndArchivedCarried() {
        #expect(makeSUT(F.sightedMember).viewKind == .sighted)
        #expect(makeSUT(F.blindOwner).viewKind == .recipient)
        #expect(makeSUT(F.sightedMember).isArchived == false)
        #expect(makeSUT(F.sightedMember, status: .archived).isArchived)
        #expect(makeSUT(F.sightedMember, status: .archived).viewKind == .sighted)
    }

    @Test("Every flag combination and status gives the plus the rules give")
    func exhaustivePlus() {
        for bits in 0..<(1 << 12) {
            let flags = ListFixtures.flags(bits: bits)
            let capabilities = ListFixtures.capabilities(flags)
            for status in [ListStatus.draft, .active, .archived] {
                let expected: ListPlusAction?
                if status == .archived || !flags.canCreateItem {
                    expected = nil
                } else if flags.canAddOffList && flags.canSeeGiftActivity && !flags.isRecipient {
                    expected = .addSurprise
                } else {
                    expected = .addItem
                }
                #expect(makeSUT(capabilities, status: status).plus == expected, "bits \(bits) \(status)")
            }
        }
    }
}
