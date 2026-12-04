//
//  ListMembersSheetViewerRoleTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-7 (orchestrator decision): a viewer-role roster member gets the role label "Viewer" in the
//  Members sheet, and the Remove rules for that row follow the flags like any other roster member.
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("List members sheet viewer role Tests")
struct ListMembersSheetViewerRoleTests {

    private func makeSUT(canManage: Bool) -> ListMembersSheetContent {
        let viewer = ListMember(
            id: "m-v", userId: "u-viewer", displayName: "Vera Viewer", email: nil, role: .viewer,
            status: .active, invitedAt: Date(timeIntervalSince1970: 1_767_600_000), acceptedAt: nil, expiresAt: nil
        )
        let caps = ListDetailActionsFixtures.caps(canSeeMembers: true, canManageMembers: canManage)
        let detail = ListDetail(
            id: "list-1", name: "Fake Family List", theme: nil, year: 2026,
            visibility: .private, status: .active,
            recipient: ListPerson(id: "r-1", displayName: "Ann"),
            owner: ListPerson(id: "owner-1", displayName: "Olivia Owner"), coOwner: nil,
            myRole: .member, capabilities: caps, memberCount: 0, itemCount: nil, purchasedCount: nil,
            createdAt: Date(timeIntervalSince1970: 1_767_600_000),
            updatedAt: Date(timeIntervalSince1970: 1_767_686_400), members: [viewer]
        )
        return ListMembersSheetContent(detail: detail, currentUserID: "u-me")
    }

    @Test("A viewer-role roster member is labelled Viewer")
    func viewerLabel() {
        let row = makeSUT(canManage: false).rows.first { $0.id == "u-viewer" }
        #expect(row?.roleLabel == "Viewer")
        #expect(row?.initial == "V")
    }

    @Test("A viewer-role member gets a member Remove only when the flags allow managing members")
    func viewerRemoveFollowsTheFlag() {
        #expect(makeSUT(canManage: true).rows.first { $0.id == "u-viewer" }?.remove
            == .init(kind: .member, accessibilityLabel: "Remove Vera Viewer"))
        #expect(makeSUT(canManage: false).rows.first { $0.id == "u-viewer" }?.remove == nil)
    }
}
