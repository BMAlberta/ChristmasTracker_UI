//
//  ListArchiveConfirmationTests.swift
//  ChristmasTrackerTests
//
//  Story I3c-A: the Archive List confirmation texts (deleting a list is presented as ARCHIVING it).
//  LST1-7: `ListArchiveConfirmation` was deleted. Its copy said items and purchases can still be recorded on an
//  archived list, which is wrong (D5: archived lists are read-only, no restore). Every test below pins the
//  same intent on the replacement, `ListDestructiveCopy.archive(listName:)`; the message and title tests pin
//  the new, corrected wording (the full wording is also covered by ListDestructiveCopyTests).
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("List archive confirmation Tests")
struct ListArchiveConfirmationTests {

    private let name = "Fake Family List"
    private var copy: ListDestructiveCopy { ListDestructiveCopy.archive(listName: name) }

    @Test("The title asks whether to archive the list and names it")
    func title() {
        #expect(copy.title == "Archive Fake Family List?")
    }

    @Test("The message says the list is read-only for everyone and cannot be restored (it no longer promises more purchases)")
    func message() {
        #expect(copy.message
            == "The list becomes read-only for everyone. It cannot be restored. What is already on it stays.")
    }

    @Test("The confirm button is Archive list")
    func buttonAndAction() {
        #expect(copy.confirmTitle == "Archive list")
        #expect(copy.cancelTitle == "Cancel")
    }

    @Test("The texts never say delete or removed")
    func noDeleteWording() {
        for text in [copy.title, copy.message, copy.confirmTitle, copy.cancelTitle] {
            let lower = text.lowercased()
            #expect(!lower.contains("delete"), "'\(text)'")
            #expect(!lower.contains("removed"), "'\(text)'")
        }
    }

    @Test("The message names no list id and has no format placeholder")
    func messageIsGeneric() {
        #expect(!copy.message.contains("list-"))
        #expect(!copy.message.contains("%@"))
        #expect(!copy.message.contains(name))
    }

    @Test("The archive and leave confirmations are different")
    func differsFromLeave() {
        let leave = ListDestructiveCopy.leave(listName: name)
        #expect(copy.confirmTitle != leave.confirmTitle)
        #expect(copy.title != leave.title)
    }
}
