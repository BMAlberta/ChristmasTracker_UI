//
//  CreateListNamePrefillTests.swift
//  ChristmasTrackerTests
//
//  FRM1-3 (spec 04 section 3.2, FRM-1): the Create list name starts as "NAME's YEAR Christmas List" and follows
//  the recipient and the year until the person edits it; after that it is never overwritten.
//
//  Assumed interface (Gate 1 leaves the names open):
//    CreateListNamePrefill(recipientFirstName: String?, year: Int)   nil first name = yourself
//    .name, .isEdited, mutating recipientChanged(firstName:), yearChanged(_:), edited(to:)
//    static CreateListNamePrefill.suggestedName(recipientFirstName:year:)
//

import Testing
@testable import ChristmasTracker

@Suite("CreateListNamePrefill")
struct CreateListNamePrefillTests {

    private func makeSUT(firstName: String? = nil, year: Int = 2026) -> CreateListNamePrefill {
        CreateListNamePrefill(recipientFirstName: firstName, year: year)
    }

    @Test("A child reads NAME's YEAR Christmas List, with the first name as stored")
    func childName() {
        #expect(makeSUT(firstName: "Tommy").name == "Tommy's 2026 Christmas List")
        #expect(CreateListNamePrefill.suggestedName(recipientFirstName: "Dana", year: 2030) == "Dana's 2030 Christmas List")
    }

    @Test("Yourself reads My YEAR Christmas List (also when there are no children)")
    func selfName() {
        #expect(makeSUT(firstName: nil).name == "My 2026 Christmas List")
        #expect(CreateListNamePrefill.suggestedName(recipientFirstName: nil, year: 2027) == "My 2027 Christmas List")
    }

    @Test("It starts not edited")
    func startsUnedited() {
        #expect(!makeSUT().isEdited)
    }

    @Test("Changing the recipient updates the name until it is edited")
    func recipientChangeUpdates() {
        var sut = makeSUT()
        sut.recipientChanged(firstName: "Tommy")
        #expect(sut.name == "Tommy's 2026 Christmas List")
        sut.recipientChanged(firstName: nil)
        #expect(sut.name == "My 2026 Christmas List")
        #expect(!sut.isEdited)
    }

    @Test("Changing the year updates the name until it is edited, and keeps the recipient")
    func yearChangeUpdates() {
        var sut = makeSUT(firstName: "Tommy")
        sut.yearChanged(2027)
        #expect(sut.name == "Tommy's 2027 Christmas List")
        sut.recipientChanged(firstName: nil)
        #expect(sut.name == "My 2027 Christmas List")
    }

    @Test("After an edit neither a recipient change nor a year change overwrites the name")
    func editedIsNeverOverwritten() {
        var sut = makeSUT(firstName: "Tommy")
        sut.edited(to: "Tommy's wishes")
        #expect(sut.isEdited)
        sut.recipientChanged(firstName: "Dana")
        sut.yearChanged(2028)
        #expect(sut.name == "Tommy's wishes")
    }

    @Test("Editing the text back to the suggested text still counts as edited")
    func editingBackToEqualTextStillCountsAsEdited() {
        var sut = makeSUT(firstName: "Tommy")
        sut.edited(to: "Tommy's 2026 Christmas List")
        #expect(sut.isEdited)
        sut.recipientChanged(firstName: "Dana")
        #expect(sut.name == "Tommy's 2026 Christmas List")
    }

    @Test("Clearing the name is an edit: it stays empty and the Add a name label shows")
    func clearingIsAnEdit() {
        var sut = makeSUT(firstName: "Tommy")
        sut.edited(to: "")
        sut.yearChanged(2029)
        #expect(sut.name.isEmpty)
        #expect(sut.isEdited)
    }
}
