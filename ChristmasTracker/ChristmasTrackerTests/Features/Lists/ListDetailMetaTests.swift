//
//  ListDetailMetaTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-2: isCoOwner is true only for the list's co-owner who is not the recipient.
//

import Testing
@testable import ChristmasTracker

@Suite("List detail meta Tests")
struct ListDetailMetaTests {
    typealias F = ListDetailActionsFixtures

    private let me = "user-me"

    private func makeSUT(
        capabilities: ListCapabilities,
        owner: String = "owner-1",
        recipient: String = "recipient-1",
        coOwner: String?
    ) -> GiftList {
        F.giftList(
            capabilities: capabilities,
            owner: F.person(owner),
            recipient: F.person(recipient),
            coOwner: coOwner.map { F.person($0) }
        )
    }

    @Test("The co-owner who is not the recipient is a co-owner")
    func coOwnerIsCoOwner() {
        let list = makeSUT(capabilities: F.blindCoOwner, coOwner: me)
        #expect(ListDetailMeta.isCoOwner(list: list, currentUserID: me))
    }

    @Test("The owner is not a co-owner")
    func ownerIsNotCoOwner() {
        let list = makeSUT(capabilities: F.sightedOwner, owner: me, coOwner: "someone-else")
        #expect(ListDetailMeta.isCoOwner(list: list, currentUserID: me) == false)
    }

    @Test("A recipient is not a co-owner even if the id matches the co-owner")
    func recipientIsNotCoOwner() {
        let list = makeSUT(capabilities: F.blindOwner, recipient: me, coOwner: me)
        #expect(ListDetailMeta.isCoOwner(list: list, currentUserID: me) == false)
    }

    @Test("Another user is not a co-owner")
    func otherUserIsNotCoOwner() {
        let list = makeSUT(capabilities: F.sightedMember, coOwner: "co-owner-9")
        #expect(ListDetailMeta.isCoOwner(list: list, currentUserID: me) == false)
    }

    @Test("A list with no co-owner has no co-owner")
    func nilCoOwner() {
        let list = makeSUT(capabilities: F.sightedMember, coOwner: nil)
        #expect(ListDetailMeta.isCoOwner(list: list, currentUserID: me) == false)
        #expect(ListDetailMeta.isCoOwner(list: list, currentUserID: "") == false)
    }

    @Test("Role is not consulted: the result follows the id and isRecipient only")
    func roleNotConsulted() {
        let coOwnerList = F.giftList(
            capabilities: F.blindCoOwner, coOwner: F.person(me)
        )
        #expect(ListDetailMeta.isCoOwner(list: coOwnerList, currentUserID: me))
    }
}
