//
//  ListDetailActionsMenuTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-2: menu rows by flag, in order.
//

import Testing
@testable import ChristmasTracker

@Suite("List detail menu rows Tests")
struct ListDetailActionsMenuTests {
    typealias F = ListDetailActionsFixtures

    private func makeSUT(_ capabilities: ListCapabilities, status: ListStatus = .active) -> ListDetailActions {
        ListDetailActions(capabilities: capabilities, status: status)
    }

    @Test("Blind owner: edit, members, archive (cannot leave)")
    func blindOwnerRows() {
        #expect(makeSUT(F.blindOwner).menuRows == [.editList, .members, .archive])
    }

    @Test("Sighted owner of a child list: edit, members, archive")
    func sightedOwnerRows() {
        #expect(makeSUT(F.sightedOwner).menuRows == [.editList, .members, .archive])
    }

    @Test("Blind co-owner: edit, members, archive")
    func blindCoOwnerRows() {
        #expect(makeSUT(F.blindCoOwner).menuRows == [.editList, .members, .archive])
    }

    @Test("Member: members and leave")
    func memberRows() {
        #expect(makeSUT(F.sightedMember).menuRows == [.members, .leave])
    }

    @Test("Viewer gets leave only")
    func viewerRows() {
        #expect(makeSUT(F.viewer).menuRows == [.leave])
    }

    @Test("A user with no menu flags has an empty menu")
    func emptyMenu() {
        #expect(makeSUT(F.caps()).menuRows.isEmpty)
    }

    @Test("All menu flags true gives every row in order")
    func allRowsInOrder() {
        #expect(makeSUT(F.recipientOwnerAllTrue).menuRows == [.editList, .members, .archive, .leave])
    }

    @Test("Archived hides archive but keeps the other rows")
    func archivedHidesArchive() {
        #expect(makeSUT(F.sightedOwner, status: .archived).menuRows == [.editList, .members])
        #expect(makeSUT(F.recipientOwnerAllTrue, status: .archived).menuRows == [.editList, .members, .leave])
    }

    @Test("Archived viewer still gets leave")
    func archivedViewerLeave() {
        #expect(makeSUT(F.viewer, status: .archived).menuRows == [.leave])
    }

    @Test("canOpenMembers matches the members row")
    func canOpenMembersMatchesRow() {
        #expect(makeSUT(F.sightedOwner).canOpenMembers)
        #expect(makeSUT(F.sightedMember).canOpenMembers)
        #expect(makeSUT(F.viewer).canOpenMembers == false)
        #expect(makeSUT(F.caps()).canOpenMembers == false)
    }

    @Test("Every flag combination and status gives the rows the rules give, in order")
    func exhaustiveMenu() {
        for bits in 0..<(1 << 12) {
            let flags = ListFixtures.flags(bits: bits)
            let capabilities = ListFixtures.capabilities(flags)
            for status in [ListStatus.draft, .active, .archived] {
                var expected: [ListMenuRow] = []
                if flags.canEditList { expected.append(.editList) }
                if flags.canSeeMembers { expected.append(.members) }
                if flags.canDeleteList && status != .archived { expected.append(.archive) }
                if flags.canLeaveList { expected.append(.leave) }
                let sut = makeSUT(capabilities, status: status)
                #expect(sut.menuRows == expected, "bits \(bits) \(status)")
                #expect(sut.canOpenMembers == expected.contains(.members), "bits \(bits) \(status)")
            }
        }
    }

    @Test("There is no purchases row: the menu only has the four documented rows")
    func noPurchasesRow() {
        let known: Set<String> = ["editList", "members", "archive", "leave"]
        for bits in 0..<(1 << 12) {
            let capabilities = ListFixtures.capabilities(ListFixtures.flags(bits: bits))
            for row in makeSUT(capabilities).menuRows {
                #expect(known.contains("\(row)"), "unexpected row \(row)")
                #expect(!"\(row)".lowercased().contains("purchase"))
            }
        }
    }
}
