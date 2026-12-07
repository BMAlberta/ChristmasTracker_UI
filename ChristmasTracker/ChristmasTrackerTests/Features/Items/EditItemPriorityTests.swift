//
//  EditItemPriorityTests.swift
//  ChristmasTrackerTests
//
//  FRM1-5 (spec 04 section 5.4; FRM-26): priority on the Edit item form. The control opens on the band of the stored
//  number and the line shows the stored number, so an item stored as 4 reads "Medium (4)". Tapping the band that is
//  already selected changes nothing. The number is sent only when the band changes: choosing Low on an item stored as 4
//  sends 8 and ONLY priority; going back to the stored band restores the stored number, so nothing is sent.
//
//  Assumed interface (EditItemFormState as in EditItemFormStateTests):
//    .priority: Int                          the number the line shows; the stored one until the band changes
//    .priorityBand: PriorityBand             the selected segment
//    mutating selectPriority(_ band: PriorityBand)
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("EditItemFormState priority")
struct EditItemPriorityTests {

    private func makeSUT(priority: Int = 4) -> EditItemFormState {
        EditItemFormState(item: ItemFormFixtures.item(priority: priority))
    }

    @Test("The control opens on the stored band and shows the stored number", arguments: [
        (1, PriorityBand.high, "High (1)"), (3, .high, "High (3)"), (4, .medium, "Medium (4)"),
        (6, .medium, "Medium (6)"), (7, .low, "Low (7)"), (10, .low, "Low (10)")
    ])
    func opensOnTheStoredBand(stored: Int, band: PriorityBand, line: String) {
        let sut = makeSUT(priority: stored)
        #expect(sut.priorityBand == band)
        #expect(sut.priority == stored)
        #expect(PriorityBand.lineText(for: sut.priority) == line)
        #expect(!sut.isDirty)
    }

    @Test("An item stored as 4 reads Medium (4) and speaks Medium priority, 4 (FRM-26)")
    func storedFour() {
        let sut = makeSUT(priority: 4)
        #expect(PriorityBand.lineText(for: sut.priority) == "Medium (4)")
        #expect(PriorityBand.accessibilityValue(for: sut.priority) == "Medium priority, 4")
    }

    @Test("Tapping the band that is already selected changes nothing and sends nothing (FRM-26)")
    func tappingTheSelectedBand() {
        var sut = makeSUT(priority: 4)
        sut.selectPriority(.medium)
        #expect(sut.priority == 4)
        #expect(sut.priorityBand == .medium)
        #expect(!sut.isDirty)
        #expect(sut.makeInput() == nil)
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
    }

    @Test("Choosing Low on an item stored as 4 sends 8 and only priority (FRM-26)")
    func choosingLow() throws {
        var sut = makeSUT(priority: 4)
        sut.selectPriority(.low)
        #expect(sut.priority == 8)
        #expect(PriorityBand.lineText(for: sut.priority) == "Low (8)")
        #expect(sut.actionBar.label(isBusy: false) == "Save changes")
        #expect(try #require(sut.makeInput()) == UpdateItemInput(priority: 8))
    }

    @Test("Choosing High on an item stored as 4 sends 2 and only priority")
    func choosingHigh() throws {
        var sut = makeSUT(priority: 4)
        sut.selectPriority(.high)
        #expect(try #require(sut.makeInput()) == UpdateItemInput(priority: 2))
    }

    @Test("Choosing another band, then the stored band again, restores the stored number and sends nothing")
    func backToTheStoredBand() {
        var sut = makeSUT(priority: 4)
        sut.selectPriority(.low)
        sut.selectPriority(.medium)
        #expect(sut.priority == 4, "the stored number, not the representative 5")
        #expect(sut.makeInput() == nil)
        #expect(!sut.isDirty)
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
    }

    @Test("A stored 9 (Low) moved to High and back is 9 again")
    func storedNineRoundTrip() {
        var sut = makeSUT(priority: 9)
        sut.selectPriority(.high)
        #expect(sut.priority == 2)
        sut.selectPriority(.low)
        #expect(sut.priority == 9)
        #expect(sut.makeInput() == nil)
    }

    @Test("Choosing a different band sends the representative number, whatever the stored number", arguments: [
        (1, PriorityBand.medium, 5), (3, .low, 8), (6, .high, 2), (10, .medium, 5), (7, .high, 2)
    ])
    func differentBandSendsTheRepresentative(stored: Int, chosen: PriorityBand, sent: Int) throws {
        var sut = makeSUT(priority: stored)
        sut.selectPriority(chosen)
        #expect(try #require(sut.makeInput()) == UpdateItemInput(priority: sent))
    }

    @Test("Priority travels with the other changes of the same save")
    func withOtherChanges() throws {
        var sut = makeSUT(priority: 4)
        sut.name = "New"
        sut.selectPriority(.low)
        #expect(try #require(sut.makeInput()) == UpdateItemInput(name: "New", priority: 8))
    }

    @Test("Another change without a band change does not send priority")
    func otherChangeNoPriority() throws {
        var sut = makeSUT(priority: 4)
        sut.name = "New"
        sut.selectPriority(.medium)
        #expect(try #require(sut.makeInput()).priority == nil)
    }
}
