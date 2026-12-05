//
//  RecordPurchaseCostRevealTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-5 (B3), criterion 4: the model behind RecordPurchaseQuickSheet (RecordPurchaseModel) reveals a cost
//  issue on blur (costFieldDidLoseFocus) and on a tap of the disabled button (recordTappedWhileDisabled), clears
//  it when the text becomes valid, updates it live while revealed, and a revealed issue never changes the label
//  words. A tap while invalid sends nothing.
//
//  Covers RecordPurchaseModel.revealedCostIssue, costFieldDidLoseFocus, recordTappedWhileDisabled.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Record purchase cost reveal Tests", .timeLimit(.minutes(1)))
@MainActor
struct RecordPurchaseCostRevealTests {

    private func makeSUT() async -> RecordPurchaseModelSUT {
        await makeRecordPurchaseModelSUT()
    }

    private func title(_ sut: RecordPurchaseModelSUT) -> String {
        RecordPurchaseQuickCopy.primaryTitle(canRecord: sut.model.formState.costAndQuantityAreValid)
    }

    @Test("nothing is revealed before the field is used")
    func startsHidden() async {
        let sut = await makeSUT()
        #expect(sut.model.revealedCostIssue == nil)
        sut.model.input.totalCostText = "abc"
        #expect(sut.model.revealedCostIssue == nil, "typing alone must not reveal")
    }

    @Test("losing focus with unreadable text reveals unreadable", arguments: ["abc", "12.345", "0", "-5"])
    func blurRevealsUnreadable(text: String) async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = text
        sut.model.costFieldDidLoseFocus()
        #expect(sut.model.revealedCostIssue == .unreadable, "\(text)")
    }

    @Test("an empty field that lost focus reveals unreadable")
    func blurEmptyRevealsUnreadable() async {
        let sut = await makeSUT()
        sut.model.costFieldDidLoseFocus()
        #expect(sut.model.revealedCostIssue == .unreadable)
    }

    @Test("losing focus with a too large amount reveals tooLarge")
    func blurRevealsTooLarge() async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = "1000000"
        sut.model.costFieldDidLoseFocus()
        #expect(sut.model.revealedCostIssue == .tooLarge)
    }

    @Test("losing focus with a valid amount reveals nothing", arguments: ["25.50", "1,234.50", "999999.99"])
    func blurValidRevealsNothing(text: String) async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = text
        sut.model.costFieldDidLoseFocus()
        #expect(sut.model.revealedCostIssue == nil, "\(text)")
    }

    @Test("a tap on the disabled button reveals the issue for the current text")
    func disabledTapReveals() async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = "abc"
        sut.model.recordTappedWhileDisabled()
        #expect(sut.model.revealedCostIssue == .unreadable)

        let other = await makeSUT()
        other.model.input.totalCostText = "1000000"
        other.model.recordTappedWhileDisabled()
        #expect(other.model.revealedCostIssue == .tooLarge)
    }

    @Test("a tap on the disabled button with empty text reveals unreadable")
    func disabledTapEmptyReveals() async {
        let sut = await makeSUT()
        sut.model.recordTappedWhileDisabled()
        #expect(sut.model.revealedCostIssue == .unreadable)
    }

    @Test("a tap while the cost is invalid sends nothing and finishes nothing")
    func disabledTapSendsNothing() async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = "abc"
        sut.model.recordTappedWhileDisabled()
        #expect(sut.repo.callCount == 0)
        #expect(sut.model.finish == nil)
        #expect(!sut.model.isSubmitting)
    }

    @Test("editing to a valid amount clears the revealed issue")
    func validEditClears() async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = "abc"
        sut.model.recordTappedWhileDisabled()
        #expect(sut.model.revealedCostIssue == .unreadable)
        sut.model.input.totalCostText = "24.99"
        #expect(sut.model.revealedCostIssue == nil)
    }

    @Test("a valid amount never shows an issue, even if one was revealed earlier and the text is valid again")
    func validTextAlwaysNil() async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = "1000000"
        sut.model.costFieldDidLoseFocus()
        sut.model.input.totalCostText = "1,234.50"
        #expect(sut.model.revealedCostIssue == nil)
    }

    @Test("after a revealed error is fixed, the next invalid edit shows an error at once, with no new blur or tap")
    func errorReturnsImmediatelyAfterAFix() async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = "abc"
        sut.model.recordTappedWhileDisabled()
        #expect(sut.model.revealedCostIssue == .unreadable)

        sut.model.input.totalCostText = "24.99"
        #expect(sut.model.revealedCostIssue == nil, "nil while the text is valid")

        sut.model.input.totalCostText = "24.999"
        #expect(sut.model.revealedCostIssue == .unreadable, "the next invalid edit shows the error immediately")
        sut.model.input.totalCostText = "1000000"
        #expect(sut.model.revealedCostIssue == .tooLarge)
        sut.model.input.totalCostText = "5"
        #expect(sut.model.revealedCostIssue == nil)
    }

    @Test("editing to another invalid value while revealed updates the issue live")
    func invalidEditUpdatesLive() async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = "abc"
        sut.model.costFieldDidLoseFocus()
        #expect(sut.model.revealedCostIssue == .unreadable)
        sut.model.input.totalCostText = "1000000"
        #expect(sut.model.revealedCostIssue == .tooLarge)
        sut.model.input.totalCostText = "12.345"
        #expect(sut.model.revealedCostIssue == .unreadable)
    }

    @Test("the label words do not change when an issue is revealed")
    func labelUnchangedByReveal() async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = "abc"
        #expect(title(sut) == "Enter the total cost")
        sut.model.recordTappedWhileDisabled()
        #expect(sut.model.revealedCostIssue != nil)
        #expect(title(sut) == "Enter the total cost")
        sut.model.input.totalCostText = "1000000"
        #expect(title(sut) == "Enter the total cost")
        sut.model.input.totalCostText = "24.99"
        #expect(title(sut) == "Record purchase")
    }

    @Test("a valid amount still records after an issue was revealed and fixed")
    func recordsAfterFix() async {
        let sut = await makeSUT()
        sut.model.input.totalCostText = "abc"
        sut.model.recordTappedWhileDisabled()
        sut.model.input.totalCostText = "25.50"
        #expect(sut.model.canTapRecord)
        sut.repo.enqueue(created: PurchaseFixtures.recordedPurchase())
        await sut.model.recordTapped()
        #expect(sut.repo.callCount == 1)
        #expect(sut.model.revealedCostIssue == nil)
    }
}
