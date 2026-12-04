//
//  ListDetailViewKindTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-2: view kind derives from capability flags only.
//

import Testing
@testable import ChristmasTracker

@Suite("List detail view kind Tests")
struct ListDetailViewKindTests {
    typealias F = ListDetailActionsFixtures

    private func makeSUT(_ capabilities: ListCapabilities) -> ListDetailViewKind {
        ListDetailViewKind(capabilities)
    }

    @Test("A blind owner of a self list is a recipient")
    func blindOwnerIsRecipient() {
        #expect(makeSUT(F.blindOwner) == .recipient)
    }

    @Test("A recipient who is also the owner with every flag true is still a recipient")
    func recipientWithAllFlagsTrueIsRecipient() {
        #expect(makeSUT(F.recipientOwnerAllTrue) == .recipient)
    }

    @Test("A blind co-owner of a self list is a blind contributor")
    func blindCoOwnerIsBlindContributor() {
        #expect(makeSUT(F.blindCoOwner) == .blindContributor)
    }

    @Test("A viewer member is a viewer")
    func viewerIsViewer() {
        #expect(makeSUT(F.viewer) == .viewer)
    }

    @Test("A sighted shopper is sighted")
    func shopperIsSighted() {
        #expect(makeSUT(F.sightedShopper) == .sighted)
    }

    @Test("A sighted member with canAddOffList is sighted")
    func memberIsSighted() {
        #expect(makeSUT(F.sightedMember) == .sighted)
    }

    @Test("A sighted owner of a child list is sighted")
    func sightedOwnerIsSighted() {
        #expect(makeSUT(F.sightedOwner) == .sighted)
    }

    @Test("Not recipient, blind, can create only: blind contributor")
    func blindCanCreateOnly() {
        #expect(makeSUT(F.caps(canCreateItem: true)) == .blindContributor)
    }

    @Test("Not recipient, blind, can edit only: blind contributor")
    func blindCanEditOnly() {
        #expect(makeSUT(F.caps(canEditList: true)) == .blindContributor)
    }

    @Test("Not recipient, blind, cannot create or edit: viewer, even with other management flags")
    func blindWithoutCreateOrEditIsViewer() {
        #expect(makeSUT(F.caps(canSeeMembers: true, canDeleteList: true, canLeaveList: true)) == .viewer)
        #expect(makeSUT(F.caps()) == .viewer)
    }

    @Test("Recipient with no other flags is a recipient")
    func bareRecipient() {
        #expect(makeSUT(F.caps(isRecipient: true)) == .recipient)
    }

    @Test("isBlind is true for every kind except sighted")
    func isBlindByKind() {
        #expect(ListDetailViewKind.sighted.isBlind == false)
        #expect(ListDetailViewKind.recipient.isBlind)
        #expect(ListDetailViewKind.blindContributor.isBlind)
        #expect(ListDetailViewKind.viewer.isBlind)
    }

    @Test("Every flag combination maps to the kind the rules give")
    func exhaustiveFlagCombinations() {
        for bits in 0..<(1 << 12) {
            let flags = ListFixtures.flags(bits: bits)
            let capabilities = ListFixtures.capabilities(flags)
            let expected: ListDetailViewKind
            if flags.isRecipient {
                expected = .recipient
            } else if flags.canSeeGiftActivity {
                expected = .sighted
            } else if flags.canCreateItem || flags.canEditList {
                expected = .blindContributor
            } else {
                expected = .viewer
            }
            #expect(makeSUT(capabilities) == expected, "bits \(bits)")
        }
    }
}
