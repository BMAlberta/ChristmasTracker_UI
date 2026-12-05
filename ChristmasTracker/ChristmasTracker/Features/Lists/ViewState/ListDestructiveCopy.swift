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

    /// POLISH1 B1: the title names the list; the message names the recipient ("Ann's list") and says that
    /// recorded purchases still count toward the buyer's spend and budget.
    static func archive(listName: String, recipientName: String) -> ListDestructiveCopy {
        ListDestructiveCopy(
            title: "Archive \(listName)?",
            message: "\(recipientName)'s list becomes read-only. Items stay, and purchases already recorded "
                + "still count toward your spend and budget. This can't be undone.",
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
