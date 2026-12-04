//
//  ListMembersSheetAvailabilityTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-7 fix round: the Members sheet content draws the roster, the Remove buttons, the owner-only note and
//  Add a member only when `ListMembersSheetRules.isAvailable` (canSeeMembers). The screen reads the confirm path
//  (which Remove targets exist) from the same content, so a Remove shown can never silently do nothing.
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("List members sheet availability Tests")
struct ListMembersSheetAvailabilityTests {
    typealias F = ListDetailActionsFixtures

    private func makeSUT(caps: ListCapabilities, currentUserID: String? = "u-me") -> ListMembersSheetContent {
        let member = ListMember(
            id: "m-1", userId: "u-alice", displayName: "alice smith", email: nil, role: .member, status: .active,
            invitedAt: Date(timeIntervalSince1970: 1_767_600_000), acceptedAt: nil, expiresAt: nil
        )
        let detail = ListDetail(
            id: "list-1", name: "Fake Family List", theme: nil, year: 2026,
            visibility: .private, status: .active,
            recipient: ListPerson(id: "r-1", displayName: "Ann"),
            owner: ListPerson(id: "owner-1", displayName: "Olivia Owner"),
            coOwner: ListPerson(id: "co-1", displayName: "Casey Coowner"),
            myRole: .member, capabilities: caps, memberCount: 0, itemCount: nil, purchasedCount: nil,
            createdAt: Date(timeIntervalSince1970: 1_767_600_000),
            updatedAt: Date(timeIntervalSince1970: 1_767_686_400), members: [member]
        )
        return ListMembersSheetContent(detail: detail, currentUserID: currentUserID)
    }

    @Test("Without canSeeMembers a non-nil roster gives no member rows, no Remove, no note and no Add")
    func unavailableDrawsNoRoster() {
        let caps = F.caps(canSeeMembers: false, canManageMembers: true, canSetCoOwner: true)
        let sut = makeSUT(caps: caps)
        #expect(sut.rows.map(\.id) == ["owner-1", "co-1"])
        #expect(sut.rows.allSatisfy { $0.remove == nil })
        #expect(sut.ownerOnlyNote == nil)
        #expect(sut.showsAddMember == false)
        #expect(sut.removableMemberIDs.isEmpty)
        #expect(sut.hasCoOwnerRemove == false)
    }

    @Test("The note is also hidden without canSeeMembers")
    func unavailableHidesTheNote() {
        let caps = F.caps(canSeeMembers: false, canManageMembers: true, canSetCoOwner: false)
        #expect(makeSUT(caps: caps).ownerOnlyNote == nil)
    }

    @Test("The confirm targets are exactly the removable member ids and the co-owner Remove the sheet draws")
    func confirmTargetsMatchTheDrawnRemoves() {
        let caps = F.caps(canSeeMembers: true, canManageMembers: true, canSetCoOwner: true)
        let sut = makeSUT(caps: caps)
        #expect(sut.removableMemberIDs == ["u-alice"])
        #expect(sut.hasCoOwnerRemove)
        let drawn = Set(sut.rows.filter { $0.remove != nil }.map(\.id))
        #expect(drawn == sut.removableMemberIDs.union(["co-1"]))
    }

    @Test("A co-owner who manages members but cannot set the co-owner has member targets only")
    func managerHasNoCoOwnerTarget() {
        let caps = F.caps(canSeeMembers: true, canManageMembers: true, canSetCoOwner: false)
        let sut = makeSUT(caps: caps)
        #expect(sut.removableMemberIDs == ["u-alice"])
        #expect(sut.hasCoOwnerRemove == false)
    }

    @Test("The current user is never a confirm target")
    func currentUserIsNotATarget() {
        let caps = F.caps(canSeeMembers: true, canManageMembers: true, canSetCoOwner: true)
        let sut = makeSUT(caps: caps, currentUserID: "u-alice")
        #expect(sut.removableMemberIDs.isEmpty)
    }
}
