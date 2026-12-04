//
//  ListMembersSheetContent.swift
//  ChristmasTracker
//
//  LST1-7: the pure content of the Members sheet (spec 02 section 9): the title, the subtitle, one row per
//  person (owner, co-owner, then the active roster), which rows get a Remove button and the owner-only
//  note. Every affordance follows the capability flags through ListMembersSheetRules and
//  ListPermissions, never the viewer's own role.
//

import Foundation

nonisolated struct ListMembersSheetContent: Equatable, Sendable {
    let title: String
    let subtitle: String
    let rows: [Row]
    let ownerOnlyNote: String?
    let showsAddMember: Bool

    struct Row: Equatable, Sendable, Identifiable {
        /// The person id.
        let id: String
        let name: String
        let initial: String
        let roleLabel: String
        let remove: Remove?
    }

    struct Remove: Equatable, Sendable {
        enum Kind: Equatable, Sendable { case coOwner, member }
        let kind: Kind
        let accessibilityLabel: String
    }

    static let ownerOnlyNoteText = "Only the owner can remove a co-owner."

    init(detail: ListDetail, currentUserID: String?) {
        let rules = ListMembersSheetRules(capabilities: detail.capabilities, hasCoOwner: detail.coOwner != nil)
        // Nothing of the roster is drawn, removable or addable unless the flags make the sheet available.
        let available = rules.isAvailable
        let canManage = available && detail.capabilities.canManageMembers

        title = "Members"
        subtitle = detail.name
        ownerOnlyNote = available && rules.showsOwnerOnlyNote ? Self.ownerOnlyNoteText : nil
        showsAddMember = available && rules.showsAddMember

        var built = [Self.row(person: detail.owner, label: MemberRowKind.owner.title, remove: nil)]
        var shown: Set<String> = [detail.owner.id]
        if let coOwner = detail.coOwner {
            let isMe = coOwner.id == currentUserID
            let remove = available && rules.showsRemoveCoOwner && !isMe
                ? Remove(kind: .coOwner, accessibilityLabel: "Remove \(coOwner.displayName) as co-owner")
                : nil
            built.append(Self.row(person: coOwner, label: MemberRowKind.coOwner.title, remove: remove))
            shown.insert(coOwner.id)
        }
        let roster: [ListMember] = available ? detail.members ?? [] : []
        for member in roster where member.status == .active && !shown.contains(member.userId) {
            let remove = canManage && member.userId != currentUserID
                ? Remove(kind: .member, accessibilityLabel: "Remove \(member.displayName)")
                : nil
            let label = (member.role == .viewer ? MemberRowKind.viewer : MemberRowKind.member).title
            built.append(Row(
                id: member.userId, name: member.displayName,
                initial: Self.initial(of: member.displayName), roleLabel: label, remove: remove
            ))
            shown.insert(member.userId)
        }
        rows = built
    }

    /// The ids of the member rows that carry a Remove: the confirm path reads its targets from here, the same
    /// content the sheet draws, so a Remove shown can never confirm into nothing.
    var removableMemberIDs: Set<String> {
        Set(rows.filter { $0.remove?.kind == .member }.map(\.id))
    }

    /// True when the co-owner row carries a Remove.
    var hasCoOwnerRemove: Bool {
        rows.contains { $0.remove?.kind == .coOwner }
    }

    private static func row(person: ListPerson, label: String, remove: Remove?) -> Row {
        Row(id: person.id, name: person.displayName, initial: initial(of: person.displayName),
            roleLabel: label, remove: remove)
    }

    private static func initial(of name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "?" }
        return String(first).uppercased()
    }
}
