//
//  ListDestructiveCopy.swift
//  ChristmasTracker
//
//  LST1-7: the copy of the Archive and Leave confirmation sheets. Archived lists are read-only and have no
//  restore (D5), so the archive copy names the list and says so plainly. The wording is a default pending
//  the design chat.
//

import Foundation

nonisolated struct ListDestructiveCopy: Equatable, Sendable {
    let title: String
    let message: String
    let confirmTitle: String
    let cancelTitle: String

    static func archive(listName: String) -> ListDestructiveCopy {
        ListDestructiveCopy(
            title: "Archive \(listName)?",
            message: "The list becomes read-only for everyone. It cannot be restored. "
                + "What is already on it stays.",
            confirmTitle: "Archive list",
            cancelTitle: "Cancel"
        )
    }

    static func leave(listName: String) -> ListDestructiveCopy {
        ListDestructiveCopy(
            title: "Leave \(listName)?",
            message: "You will lose access to this list. To get back in, someone has to add you again.",
            confirmTitle: "Leave list",
            cancelTitle: "Cancel"
        )
    }
}
