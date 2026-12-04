//
//  ListMembersSheetContentTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-7: the pure content of the Members sheet (rows, role labels, initials, which rows
//  get a Remove, the owner-only note). Written against the Gate 1 interface only. The Remove and
//  note rules are restated here from the raw flags, never by calling ListMembersSheetRules.
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("List members sheet content Tests")
struct ListMembersSheetContentTests {
    typealias F = ListDetailActionsFixtures

    private static let ownerPerson = ListPerson(id: "owner-1", displayName: "Olivia Owner")
    private static let coOwnerPerson = ListPerson(id: "co-1", displayName: "Casey Coowner")

    private static func member(
        id: String, userId: String, name: String,
        role: ListMemberRole = .member, status: ListMemberStatus = .active
    ) -> ListMember {
        ListMember(
            id: id, userId: userId, displayName: name, email: nil, role: role, status: status,
            invitedAt: Date(timeIntervalSince1970: 1_767_600_000), acceptedAt: nil, expiresAt: nil
        )
    }

    private static let alice = member(id: "m-1", userId: "u-alice", name: "alice smith")
    private static let bob = member(id: "m-2", userId: "u-bob", name: "Bob Brown")

    private static func detail(
        caps: ListCapabilities,
        name: String = "Fake Family List",
        owner: ListPerson = ownerPerson,
        coOwner: ListPerson? = coOwnerPerson,
        members: [ListMember]? = [alice, bob]
    ) -> ListDetail {
        ListDetail(
            id: "list-1", name: name, theme: nil, year: 2026,
            visibility: .private, status: .active,
            recipient: ListPerson(id: "r-1", displayName: "Ann"),
            owner: owner, coOwner: coOwner, myRole: .member, capabilities: caps,
            memberCount: 0, itemCount: nil, purchasedCount: nil,
            createdAt: Date(timeIntervalSince1970: 1_767_600_000),
            updatedAt: Date(timeIntervalSince1970: 1_767_686_400),
            members: members
        )
    }

    private func makeSUT(
        caps: ListCapabilities,
        currentUserID: String? = "u-me",
        name: String = "Fake Family List",
        owner: ListPerson = ownerPerson,
        coOwner: ListPerson? = coOwnerPerson,
        members: [ListMember]? = [alice, bob]
    ) -> ListMembersSheetContent {
        ListMembersSheetContent(
            detail: Self.detail(caps: caps, name: name, owner: owner, coOwner: coOwner, members: members),
            currentUserID: currentUserID
        )
    }

    private func row(_ id: String, in sut: ListMembersSheetContent) -> ListMembersSheetContent.Row? {
        sut.rows.first { $0.id == id }
    }

    // MARK: - Title, order, labels

    @Test("Title is Members and the subtitle is the list name")
    func titleAndSubtitle() {
        let sut = makeSUT(caps: F.sightedOwner, name: "Grandma's 2026 List")
        #expect(sut.title == "Members")
        #expect(sut.subtitle == "Grandma's 2026 List")
    }

    @Test("Rows are the owner, then the co-owner, then the members in roster order")
    func rowOrder() {
        let sut = makeSUT(caps: F.sightedOwner)
        #expect(sut.rows.map(\.id) == ["owner-1", "co-1", "u-alice", "u-bob"])
        #expect(sut.rows.map(\.roleLabel) == ["Owner", "Co-owner", "Member", "Member"])
        #expect(sut.rows.map(\.name) == ["Olivia Owner", "Casey Coowner", "alice smith", "Bob Brown"])
    }

    @Test("No co-owner means no co-owner row and no note")
    func noCoOwner() {
        let sut = makeSUT(caps: F.sightedOwner, coOwner: nil)
        #expect(sut.rows.map(\.id) == ["owner-1", "u-alice", "u-bob"])
        #expect(!sut.rows.contains { $0.roleLabel == "Co-owner" })
        #expect(sut.ownerOnlyNote == nil)
    }

    @Test("A nil roster gives no member rows, only the owner and co-owner")
    func nilRoster() {
        let sut = makeSUT(caps: F.sightedOwner, members: nil)
        #expect(sut.rows.map(\.id) == ["owner-1", "co-1"])
        #expect(sut.rows.allSatisfy { $0.roleLabel != "Member" })
    }

    @Test("An empty roster gives the owner and co-owner rows only")
    func emptyRoster() {
        let sut = makeSUT(caps: F.sightedOwner, members: [])
        #expect(sut.rows.map(\.id) == ["owner-1", "co-1"])
    }

    @Test("Only active roster members appear (the existing roster state decides)")
    func onlyActiveMembers() {
        let invited = Self.member(id: "m-3", userId: "u-inv", name: "Invited", status: .invited)
        let removed = Self.member(id: "m-4", userId: "u-rem", name: "Removed", status: .removed)
        let expired = Self.member(id: "m-5", userId: "u-exp", name: "Expired", status: .expired)
        let sut = makeSUT(caps: F.sightedOwner, members: [Self.alice, invited, removed, expired, Self.bob])
        #expect(sut.rows.map(\.id) == ["owner-1", "co-1", "u-alice", "u-bob"])
    }

    @Test("A roster entry that is the owner or co-owner is not shown twice")
    func noDuplicatePeople() {
        let dupOwner = Self.member(id: "m-9", userId: "owner-1", name: "Olivia Owner")
        let dupCo = Self.member(id: "m-8", userId: "co-1", name: "Casey Coowner")
        let sut = makeSUT(caps: F.sightedOwner, members: [dupOwner, dupCo, Self.alice])
        #expect(sut.rows.map(\.id) == ["owner-1", "co-1", "u-alice"])
    }

    // MARK: - Initials

    @Test("The initial is the uppercased first letter of the name")
    func initialUppercased() {
        let sut = makeSUT(caps: F.sightedOwner)
        #expect(row("u-alice", in: sut)?.initial == "A")
        #expect(row("u-bob", in: sut)?.initial == "B")
        #expect(row("owner-1", in: sut)?.initial == "O")
    }

    @Test("An empty or blank name falls back to a question mark")
    func initialFallback() {
        let blank = Self.member(id: "m-6", userId: "u-blank", name: "")
        let spaces = Self.member(id: "m-7", userId: "u-space", name: "   ")
        let sut = makeSUT(caps: F.sightedOwner, members: [blank, spaces])
        #expect(row("u-blank", in: sut)?.initial == "?")
        #expect(row("u-space", in: sut)?.initial == "?")
    }

    // MARK: - Remove kinds and labels per persona

    @Test("Owner with a co-owner: Remove on the co-owner row and on each member")
    func ownerPersona() {
        let owner = F.caps(
            canSeeGiftActivity: true, canPurchase: true, canSeeOffList: true, canCreateItem: true,
            canSeeMembers: true, canEditList: true, canDeleteList: true,
            canManageMembers: true, canSetCoOwner: true
        )
        let sut = makeSUT(caps: owner, currentUserID: "owner-1")
        #expect(row("owner-1", in: sut)?.remove == nil)
        #expect(row("co-1", in: sut)?.remove
            == .init(kind: .coOwner, accessibilityLabel: "Remove Casey Coowner as co-owner"))
        #expect(row("u-alice", in: sut)?.remove
            == .init(kind: .member, accessibilityLabel: "Remove alice smith"))
        #expect(row("u-bob", in: sut)?.remove
            == .init(kind: .member, accessibilityLabel: "Remove Bob Brown"))
        #expect(sut.ownerOnlyNote == nil)
        #expect(sut.showsAddMember)
    }

    @Test("Co-owner viewing: no Remove on the co-owner row, the owner-only note, members removable")
    func coOwnerPersona() {
        let coOwner = F.caps(
            canSeeGiftActivity: true, canPurchase: true, canSeeOffList: true, canCreateItem: true,
            canSeeMembers: true, canEditList: true, canManageMembers: true, canLeaveList: true
        )
        let sut = makeSUT(caps: coOwner, currentUserID: "co-1")
        #expect(row("co-1", in: sut)?.remove == nil)
        #expect(row("owner-1", in: sut)?.remove == nil)
        #expect(sut.ownerOnlyNote == "Only the owner can remove a co-owner.")
        #expect(row("u-alice", in: sut)?.remove?.kind == .member)
        #expect(sut.showsAddMember)
    }

    @Test("Manager with members but not canSetCoOwner: member Remove, no co-owner Remove, note shown")
    func managerPersona() {
        let manager = F.caps(canSeeMembers: true, canManageMembers: true)
        let sut = makeSUT(caps: manager, currentUserID: "u-someone-else")
        #expect(row("co-1", in: sut)?.remove == nil)
        #expect(row("u-alice", in: sut)?.remove?.kind == .member)
        #expect(row("u-bob", in: sut)?.remove?.kind == .member)
        #expect(sut.ownerOnlyNote == "Only the owner can remove a co-owner.")
    }

    @Test("A member who cannot manage members gets no Remove anywhere, no note, no Add")
    func plainMemberPersona() {
        let sut = makeSUT(caps: F.sightedMember, currentUserID: "u-alice")
        #expect(sut.rows.allSatisfy { $0.remove == nil })
        #expect(sut.ownerOnlyNote == nil)
        #expect(sut.showsAddMember == false)
    }

    @Test("A viewer without the roster has the owner and co-owner rows at most, with no Remove or Add")
    func viewerWithoutRoster() {
        let sut = makeSUT(caps: F.viewer, currentUserID: "u-viewer", members: nil)
        #expect(sut.rows.allSatisfy { $0.remove == nil })
        #expect(sut.rows.allSatisfy { $0.roleLabel == "Owner" || $0.roleLabel == "Co-owner" })
        #expect(sut.ownerOnlyNote == nil)
        #expect(sut.showsAddMember == false)
    }

    @Test("The current user never gets Remove, even on a member row of a manager")
    func currentUserNeverRemoved() {
        let owner = F.caps(canSeeMembers: true, canManageMembers: true, canSetCoOwner: true)
        let sut = makeSUT(caps: owner, currentUserID: "u-alice")
        #expect(row("u-alice", in: sut)?.remove == nil)
        #expect(row("u-bob", in: sut)?.remove?.kind == .member)
    }

    @Test("The current user as co-owner gets no Remove even when canSetCoOwner is true")
    func currentUserCoOwnerNeverRemoved() {
        let caps = F.caps(canSeeMembers: true, canManageMembers: true, canSetCoOwner: true)
        let sut = makeSUT(caps: caps, currentUserID: "co-1")
        #expect(row("co-1", in: sut)?.remove == nil)
    }

    @Test("The owner row never gets Remove, whoever is looking")
    func ownerNeverRemoved() {
        let everything = F.recipientOwnerAllTrue
        for current in [nil, "owner-1", "u-alice", "co-1"] as [String?] {
            let sut = makeSUT(caps: everything, currentUserID: current)
            #expect(row("owner-1", in: sut)?.remove == nil, "current \(current ?? "nil")")
        }
    }

    @Test("A nil current user does not crash and still follows the flags")
    func nilCurrentUser() {
        let caps = F.caps(canSeeMembers: true, canManageMembers: true, canSetCoOwner: true)
        let sut = makeSUT(caps: caps, currentUserID: nil)
        #expect(row("co-1", in: sut)?.remove?.kind == .coOwner)
        #expect(row("u-alice", in: sut)?.remove?.kind == .member)
        #expect(row("owner-1", in: sut)?.remove == nil)
    }

    @Test("Names with apostrophes pass into the accessibility labels unchanged")
    func accessibilityLabelNames() {
        let odd = Self.member(id: "m-10", userId: "u-odd", name: "D'Arcy O'Neil")
        let coOwner = ListPerson(id: "co-1", displayName: "Zoë's Co")
        let caps = F.caps(canSeeMembers: true, canManageMembers: true, canSetCoOwner: true)
        let sut = makeSUT(caps: caps, coOwner: coOwner, members: [odd])
        #expect(row("u-odd", in: sut)?.remove?.accessibilityLabel == "Remove D'Arcy O'Neil")
        #expect(row("co-1", in: sut)?.remove?.accessibilityLabel == "Remove Zoë's Co as co-owner")
        #expect(row("co-1", in: sut)?.initial == "Z")
    }

    // MARK: - Note and Add

    @Test("ownerOnlyNote text is exact when present and nil otherwise")
    func ownerOnlyNoteText() {
        let with = makeSUT(caps: F.caps(canSeeMembers: true, canManageMembers: true))
        #expect(with.ownerOnlyNote == "Only the owner can remove a co-owner.")
        let without = makeSUT(caps: F.caps(canSeeMembers: true, canManageMembers: true, canSetCoOwner: true))
        #expect(without.ownerOnlyNote == nil)
    }

    // MARK: - Exhaustive sweep (rules restated from raw flags)

    @Test("Every flag combination follows the Remove, note and Add rules")
    func exhaustiveRules() {
        let me = "u-bob"
        for bits in 0..<(1 << 12) {
            let flags = ListFixtures.flags(bits: bits)
            let capabilities = ListFixtures.capabilities(flags)
            for hasCoOwner in [true, false] {
                let sut = makeSUT(
                    caps: capabilities, currentUserID: me,
                    coOwner: hasCoOwner ? Self.coOwnerPerson : nil
                )
                let context = "bits \(bits) coOwner \(hasCoOwner)"

                // LST1-7 fix round: every affordance below needs canSeeMembers (the sheet's availability) too.
                let sees = flags.canSeeMembers
                let expectedNote = sees && hasCoOwner && flags.canManageMembers && !flags.canSetCoOwner
                #expect((sut.ownerOnlyNote != nil) == expectedNote, "\(context)")
                #expect(sut.showsAddMember == (sees && flags.canManageMembers), "\(context)")
                if !sees {
                    #expect(!sut.rows.contains { $0.id == "u-alice" || $0.id == "u-bob" }, "\(context)")
                    #expect(sut.rows.allSatisfy { $0.remove == nil }, "\(context)")
                }

                // The owner row never carries a Remove.
                if let owner = row("owner-1", in: sut) {
                    #expect(owner.remove == nil, "\(context)")
                }
                // The co-owner row: coOwner Remove only with canSetCoOwner.
                if let coOwner = row("co-1", in: sut) {
                    #expect(hasCoOwner, "\(context)")
                    #expect((coOwner.remove != nil) == (sees && flags.canSetCoOwner), "\(context)")
                    if let remove = coOwner.remove { #expect(remove.kind == .coOwner, "\(context)") }
                } else {
                    // Without the roster the sheet is not offered, so rows are unspecified there.
                    #expect(!hasCoOwner || !flags.canSeeMembers, "\(context)")
                }
                // Member rows: member Remove only with canManageMembers, never for the current user.
                if let alice = row("u-alice", in: sut) {
                    #expect((alice.remove != nil) == (sees && flags.canManageMembers), "\(context)")
                    if let remove = alice.remove { #expect(remove.kind == .member, "\(context)") }
                }
                if let bob = row("u-bob", in: sut) {
                    #expect(bob.remove == nil, "\(context)")
                }
                // No row anywhere carries a coOwner Remove unless the flag allows it.
                if !flags.canSetCoOwner {
                    #expect(!sut.rows.contains { $0.remove?.kind == .coOwner }, "\(context)")
                }
                if !flags.canManageMembers {
                    #expect(!sut.rows.contains { $0.remove?.kind == .member }, "\(context)")
                }
            }
        }
    }

    // MARK: - Source scan (no myRole)

    private enum ScanError: Error { case rootNotFound }

    private func sourceURL(_ name: String, file: String = #filePath) throws -> URL {
        var directory = URL(fileURLWithPath: file).standardizedFileURL.deletingLastPathComponent()
        while directory.pathComponents.count > 1 {
            if directory.lastPathComponent == "ChristmasTrackerTests" {
                return directory.deletingLastPathComponent()
                    .appendingPathComponent("ChristmasTracker/Features/Lists/ViewState/\(name)")
            }
            directory = directory.deletingLastPathComponent()
        }
        throw ScanError.rootNotFound
    }

    @Test("The new ViewState files exist and never mention myRole, comments included")
    func newFilesNeverMentionMyRole() throws {
        for name in ["ListMembersSheetContent.swift", "ListDestructiveCopy.swift"] {
            let url = try sourceURL(name)
            let text = try #require(try? String(contentsOf: url, encoding: .utf8),
                                    "\(name) must exist at \(url.path)")
            #expect(!text.isEmpty)
            #expect(!text.contains("myRole"), "\(name) must not mention myRole")
        }
    }
}
