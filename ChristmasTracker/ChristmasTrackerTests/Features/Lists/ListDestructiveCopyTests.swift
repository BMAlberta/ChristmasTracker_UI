//
//  ListDestructiveCopyTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-7: the Archive and Leave confirmation copy. Archived lists are read-only and have
//  no restore (D5), so the copy must never promise more items or purchases.
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("List destructive copy Tests")
struct ListDestructiveCopyTests {

    private func makeArchive(
        _ name: String = "Fake Family List", recipient: String = "Ann"
    ) -> ListDestructiveCopy {
        ListDestructiveCopy.archive(listName: name, recipientName: recipient)
    }

    private func makeLeave(_ name: String = "Fake Family List") -> ListDestructiveCopy {
        ListDestructiveCopy.leave(listName: name)
    }

    // MARK: - Archive

    @Test("Archive title names the list")
    func archiveTitle() {
        #expect(makeArchive("Ann's 2026").title == "Archive Ann's 2026?")
    }

    @Test("Archive message names the recipient, says read-only, spend still counts and can't be undone")
    func archiveMessage() {
        let message = makeArchive(recipient: "Mia").message
        #expect(message.hasPrefix("Mia's list becomes read-only."))
        #expect(message.contains("purchases already recorded still count toward your spend and budget"))
        #expect(message.hasSuffix("This can't be undone."))
        #expect(!message.contains("What is already on it stays"))
    }

    @Test("Leave message keeps its wording and has no 'What is already on it stays'")
    func leaveMessageExact() {
        #expect(makeLeave().message
            == "You will lose access to this list. To get back in, someone has to add you again.")
    }

    @Test("Archive message never promises more purchases, items, or restoring")
    func archiveMessageNoContradiction() {
        let text = (makeArchive().message + " " + makeArchive().title).lowercased()
        for banned in ["can still be recorded", "can still be added", "can still be bought",
                       "can still be purchased", "can still be edited", "you can undo", "restore it later"] {
            #expect(!text.contains(banned), "contains '\(banned)'")
        }
    }

    @Test("Archive buttons")
    func archiveButtons() {
        #expect(makeArchive().confirmTitle == "Archive list")
        #expect(makeArchive().cancelTitle == "Cancel")
    }

    @Test("Archive copy never says delete")
    func archiveNoDelete() {
        let copy = makeArchive()
        for text in [copy.title, copy.message, copy.confirmTitle, copy.cancelTitle] {
            #expect(!text.lowercased().contains("delete"), "'\(text)'")
        }
    }

    // MARK: - Leave

    @Test("Leave title names the list")
    func leaveTitle() {
        #expect(makeLeave("Ann's 2026").title == "Leave Ann's 2026?")
    }

    @Test("Leave message says access is lost and returning needs someone to add you")
    func leaveMessage() {
        let message = makeLeave().message.lowercased()
        #expect(message.contains("lose access"))
        #expect(message.contains("add you"))
    }

    @Test("Leave message makes no purchase hint and no promise of adding or buying")
    func leaveMessageNoPurchaseHints() {
        let text = (makeLeave().message + " " + makeLeave().title).lowercased()
        for banned in ["purchase", "can still be recorded", "can still be added", "can still be bought"] {
            #expect(!text.contains(banned), "contains '\(banned)'")
        }
    }

    @Test("Leave buttons")
    func leaveButtons() {
        #expect(makeLeave().confirmTitle == "Leave list")
        #expect(makeLeave().cancelTitle == "Cancel")
    }

    // MARK: - Names

    @Test("Archive and leave are different copies")
    func differ() {
        #expect(makeArchive() != makeLeave())
        #expect(makeArchive().confirmTitle != makeLeave().confirmTitle)
        #expect(makeArchive().message != makeLeave().message)
    }

    @Test("Names with apostrophes and quotes pass through unchanged")
    func punctuationNames() {
        let name = "Mom's \"Big\" List & Co."
        #expect(makeArchive(name).title == "Archive \(name)?")
        #expect(makeLeave(name).title == "Leave \(name)?")
    }

    @Test("A long name passes through unchanged and is not truncated")
    func longName() {
        let name = String(repeating: "Grandma's Holiday Gifts ", count: 12)
        #expect(makeArchive(name).title == "Archive \(name)?")
        #expect(makeLeave(name).title == "Leave \(name)?")
    }

    @Test("The same name gives equal copies")
    func equality() {
        #expect(makeArchive("A") == makeArchive("A"))
        #expect(makeLeave("A") == makeLeave("A"))
        #expect(makeArchive("A") != makeArchive("B"))
    }
}
