//
//  MembersDialogTargetTests.swift
//  ChristmasTrackerTests
//
//  UX1b Story B1: MembersDialogTarget is a Hashable, Sendable value naming which members dialog is
//  open. Fake ids only.
//

import Testing
@testable import ChristmasTracker

@Suite("Members dialog target Tests")
struct MembersDialogTargetTests {

    // LST1-7: Leave moved to the List actions sheet, so the `.leave` target is gone; the co-owner Remove is the
    // second target of the members sheet and takes its place in these tests.
    @Test("OLD: remove was a loose flag; the co-owner target equals itself")
    func coOwnerEqualsCoOwner() {
        #expect(MembersDialogTarget.removeCoOwner == MembersDialogTarget.removeCoOwner)
    }

    @Test("Remove targets are equal only for the same user id")
    func removeEquality() {
        #expect(MembersDialogTarget.removeMember(userId: "user-1") == .removeMember(userId: "user-1"))
        #expect(MembersDialogTarget.removeMember(userId: "user-1") != .removeMember(userId: "user-2"))
    }

    @Test("The co-owner target and a member target are different targets")
    func coOwnerDiffersFromMember() {
        #expect(MembersDialogTarget.removeCoOwner != .removeMember(userId: "user-1"))
    }

    @Test("Hashing keeps one entry per distinct target")
    func hashing() {
        let set: Set<MembersDialogTarget> = [
            .removeCoOwner, .removeCoOwner, .removeMember(userId: "user-1"), .removeMember(userId: "user-1"), .removeMember(userId: "user-2")
        ]
        #expect(set.count == 3)
        #expect(set.contains(.removeMember(userId: "user-2")))
    }
}
