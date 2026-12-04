//
//  ListMembersSheetRulesTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-2: members sheet rules from flags and whether a co-owner exists.
//

import Testing
@testable import ChristmasTracker

@Suite("List members sheet rules Tests")
struct ListMembersSheetRulesTests {
    typealias F = ListDetailActionsFixtures

    private func makeSUT(_ capabilities: ListCapabilities, hasCoOwner: Bool) -> ListMembersSheetRules {
        ListMembersSheetRules(capabilities: capabilities, hasCoOwner: hasCoOwner)
    }

    @Test("Owner with a co-owner can remove the co-owner and add members")
    func ownerWithCoOwner() {
        let sut = makeSUT(F.sightedOwner, hasCoOwner: true)
        #expect(sut.isAvailable)
        #expect(sut.showsRemoveCoOwner)
        #expect(sut.showsOwnerOnlyNote == false)
        #expect(sut.showsAddMember)
    }

    @Test("Owner without a co-owner has no remove row and no note")
    func ownerWithoutCoOwner() {
        let sut = makeSUT(F.sightedOwner, hasCoOwner: false)
        #expect(sut.isAvailable)
        #expect(sut.showsRemoveCoOwner == false)
        #expect(sut.showsOwnerOnlyNote == false)
        #expect(sut.showsAddMember)
    }

    @Test("Co-owner with a co-owner present sees the owner-only note, not remove")
    func coOwnerSeesNote() {
        let sut = makeSUT(F.blindCoOwner, hasCoOwner: true)
        #expect(sut.isAvailable)
        #expect(sut.showsRemoveCoOwner == false)
        #expect(sut.showsOwnerOnlyNote)
        #expect(sut.showsAddMember)
    }

    @Test("Co-owner when hasCoOwner is false shows no note")
    func coOwnerNoCoOwnerFlag() {
        let sut = makeSUT(F.blindCoOwner, hasCoOwner: false)
        #expect(sut.showsOwnerOnlyNote == false)
        #expect(sut.showsRemoveCoOwner == false)
        #expect(sut.showsAddMember)
    }

    @Test("Member sees the sheet but no management")
    func memberRules() {
        for hasCoOwner in [true, false] {
            let sut = makeSUT(F.sightedMember, hasCoOwner: hasCoOwner)
            #expect(sut.isAvailable)
            #expect(sut.showsRemoveCoOwner == false)
            #expect(sut.showsOwnerOnlyNote == false)
            #expect(sut.showsAddMember == false)
        }
    }

    @Test("Viewer without canSeeMembers has no sheet and nothing else")
    func viewerRules() {
        for hasCoOwner in [true, false] {
            let sut = makeSUT(F.viewer, hasCoOwner: hasCoOwner)
            #expect(sut.isAvailable == false)
            #expect(sut.showsRemoveCoOwner == false)
            #expect(sut.showsOwnerOnlyNote == false)
            #expect(sut.showsAddMember == false)
        }
    }

    @Test("Every flag combination follows the stated rules")
    func exhaustiveRules() {
        for bits in 0..<(1 << 12) {
            let flags = ListFixtures.flags(bits: bits)
            let capabilities = ListFixtures.capabilities(flags)
            for hasCoOwner in [true, false] {
                let sut = makeSUT(capabilities, hasCoOwner: hasCoOwner)
                #expect(sut.isAvailable == flags.canSeeMembers, "bits \(bits)")
                #expect(sut.showsRemoveCoOwner == (hasCoOwner && flags.canSetCoOwner), "bits \(bits)")
                #expect(sut.showsOwnerOnlyNote
                        == (hasCoOwner && flags.canManageMembers && !flags.canSetCoOwner), "bits \(bits)")
                #expect(sut.showsAddMember == flags.canManageMembers, "bits \(bits)")
            }
        }
    }
}
