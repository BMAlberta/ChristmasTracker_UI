//
//  MembersDialogTarget.swift
//  ChristmasTracker
//
//  Names which members dialog is open on the list detail screen.
//

import Foundation

nonisolated enum MembersDialogTarget: Hashable, Sendable {
    case removeMember(userId: String)
    /// LST1-7: the Remove on the co-owner row of the members sheet.
    case removeCoOwner
}

/// Names which dialog is open on the edit list screen.
nonisolated enum EditListDialogTarget: Hashable, Sendable {
    case removeCoOwner
}
