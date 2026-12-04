//
//  RecordPurchaseQuickFixRoundTests.swift
//  ChristmasTrackerTests
//
//  LST1-8 fix round: the currency prefix of the cost field (the same currency and locale as the amounts), the
//  words of the primary button (cost and quantity only, never a detail field), the caps of the optional
//  fields, the budget step staying while "Record anyway" is in flight, and the swipe-away after a lost response.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Record purchase quick sheet fix round", .timeLimit(.minutes(1)))
@MainActor
struct RecordPurchaseQuickFixRoundTests {

    private func input(cost: String = "25.50", store: String = "", notes: String = "", confirmation: String = "",
                       tracking: String = "", quantity: Int = 1) -> RecordPurchaseFormInput {
        RecordPurchaseFormInput(
            quantity: quantity, totalCostText: cost, storeName: store, notes: notes,
            confirmationNumber: confirmation, trackingNumber: tracking
        )
    }

    private func state(_ input: RecordPurchaseFormInput) -> RecordPurchaseFormState {
        RecordPurchaseFormState(input: input, quantityRemaining: nil)
    }

    // MARK: Currency prefix

    @Test("the prefix is the symbol of the given currency in the given locale, never the device's own")
    func currencyPrefix() {
        let us = Locale(identifier: "en_US")
        #expect(RecordPurchaseQuickCopy.currencyPrefix(currencyCode: "USD", locale: us) == "$")
        #expect(RecordPurchaseQuickCopy.currencyPrefix(currencyCode: "EUR", locale: us) == "€")
        #expect(RecordPurchaseQuickCopy.currencyPrefix(currencyCode: "GBP", locale: us) == "£")
        let german = Locale(identifier: "de_DE")
        #expect(RecordPurchaseQuickCopy.currencyPrefix(currencyCode: "EUR", locale: german) == "€")
        #expect(RecordPurchaseQuickCopy.currencyPrefix(currencyCode: "USD", locale: german) == "$")
    }

    @Test("the prefix appears in the amounts formatted with the same pair")
    func prefixMatchesAmounts() {
        for (code, locale) in [("USD", "en_US"), ("EUR", "de_DE"), ("GBP", "en_GB"), ("USD", "en_GB")] {
            let place = Locale(identifier: locale)
            let prefix = RecordPurchaseQuickCopy.currencyPrefix(currencyCode: code, locale: place)
            let amount = MoneyText.currency(ItemFixtures.decimal("45"), code: code, locale: place)
            #expect(amount.contains(prefix), "\(code) \(locale): \(prefix) not in \(amount)")
        }
    }

    // MARK: Primary title

    @Test("a detail field over its limit does not change the cost-and-quantity validity")
    func detailFieldsDoNotMakeTheTitleSayEnterTheCost() {
        let cases = [
            input(store: String(repeating: "a", count: 201)),
            input(notes: String(repeating: "a", count: 1001)),
            input(confirmation: String(repeating: "a", count: 101)),
            input(tracking: String(repeating: "a", count: 101))
        ]
        for value in cases {
            #expect(state(value).costAndQuantityAreValid)
            #expect(!state(value).isValid, "recording stays blocked until the field is cut")
        }
    }

    @Test("a cost the parser rejects, or a quantity below 1, still reads as not valid")
    func rejectedCostStaysNotValid() {
        for cost in ["", "0", "abc", "1,234.50", "1000000", "12.345"] {
            #expect(!state(input(cost: cost)).costAndQuantityAreValid, "\(cost)")
        }
        #expect(!state(input(quantity: 0)).costAndQuantityAreValid)
        #expect(state(input(cost: "999999.99")).costAndQuantityAreValid)
    }

    // MARK: Caps

    @Test("text is cut to the limit of each optional field and a capped form is valid")
    func caps() {
        #expect(RecordPurchaseFormState.capped(String(repeating: "a", count: 250), to: RecordPurchaseFormState.storeNameMaximum).count == 200)
        #expect(RecordPurchaseFormState.capped(String(repeating: "a", count: 1500), to: RecordPurchaseFormState.notesMaximum).count == 1000)
        #expect(RecordPurchaseFormState.capped(String(repeating: "a", count: 150), to: RecordPurchaseFormState.confirmationNumberMaximum).count == 100)
        #expect(RecordPurchaseFormState.capped(String(repeating: "a", count: 150), to: RecordPurchaseFormState.trackingNumberMaximum).count == 100)
        #expect(RecordPurchaseFormState.capped("short", to: 200) == "short")
        let long = String(repeating: "a", count: 300)
        let capped = input(
            store: RecordPurchaseFormState.capped(long, to: RecordPurchaseFormState.storeNameMaximum),
            notes: RecordPurchaseFormState.capped(long + long + long + long, to: RecordPurchaseFormState.notesMaximum),
            confirmation: RecordPurchaseFormState.capped(long, to: RecordPurchaseFormState.confirmationNumberMaximum),
            tracking: RecordPurchaseFormState.capped(long, to: RecordPurchaseFormState.trackingNumberMaximum)
        )
        #expect(state(capped).isValid)
    }

    // MARK: Budget step while confirming

    @Test("while Record anyway is in flight the budget step stays: confirming, same warnings, no panel")
    func confirmingKeepsTheBudgetStep() async {
        let sut = await makeRecordPurchaseModelSUT(item: ItemFixtures.item(id: "item-1", quantity: 3))
        await sut.driveToAwaiting()
        let warnings = sut.model.pendingWarnings
        #expect(warnings.count == 2)
        #expect(sut.model.showsBudgetStep)
        #expect(!sut.model.isConfirming)

        sut.repo.enqueue(created: PurchaseFixtures.recordedPurchase(), held: true)
        let task = Task { @MainActor in await sut.model.confirmBudget() }
        await sut.repo.gate.nextHeldCall()

        #expect(sut.model.isConfirming)
        #expect(sut.model.panel == nil)
        #expect(sut.model.showsBudgetStep)
        #expect(sut.model.pendingWarnings == warnings)

        sut.repo.gate.releaseAll()
        await task.value
        #expect(!sut.model.isConfirming)
        #expect(sut.model.pendingWarnings.isEmpty)
        #expect(!sut.model.showsBudgetStep)
        #expect(sut.model.finish == .recorded(PurchaseFixtures.recordedPurchase()))
    }

    @Test("a plain first submit in flight is not a confirming state")
    func firstSubmitIsNotConfirming() async {
        let sut = await makeRecordPurchaseModelSUT(item: ItemFixtures.item(id: "item-1", quantity: 3))
        sut.fill()
        sut.repo.enqueue(created: PurchaseFixtures.recordedPurchase(), held: true)
        let task = Task { @MainActor in await sut.model.recordTapped() }
        await sut.repo.gate.nextHeldCall()

        #expect(sut.model.isSubmitting)
        #expect(!sut.model.isConfirming)
        #expect(!sut.model.showsBudgetStep)
        sut.repo.gate.releaseAll()
        await task.value
    }

    @Test("a confirmed submit that fails clears the held warnings")
    func failedConfirmedSubmitClears() async {
        let sut = await makeRecordPurchaseModelSUT(item: ItemFixtures.item(id: "item-1", quantity: 3))
        await sut.driveToAwaiting()
        sut.repo.enqueueFailure(PurchaseError.server)

        await sut.model.confirmBudget()

        #expect(!sut.model.isConfirming)
        #expect(sut.model.pendingWarnings.isEmpty)
        #expect(sut.model.errorBanner != nil)
    }

    // MARK: Dismissal after a lost response

    @Test("a dismissal without a button after an unconfirmed failure reports Check Item, in no other state")
    func finishOnDismiss() async {
        let sut = await makeRecordPurchaseModelSUT(item: ItemFixtures.item(id: "item-1", quantity: 3))
        #expect(sut.model.finishOnDismiss == nil, "editing")
        sut.fill()
        sut.repo.enqueueFailure(PurchaseError.unconfirmed)
        await sut.model.recordTapped()
        #expect(sut.model.finishOnDismiss == .checkItem)

        sut.model.checkItem()
        #expect(sut.model.finish == .checkItem)
        #expect(sut.model.finishOnDismiss == nil, "the button already reported it")
    }

    @Test("a definitive failure reports nothing on dismissal")
    func definitiveFailureDismissal() async {
        let sut = await makeRecordPurchaseModelSUT(item: ItemFixtures.item(id: "item-1", quantity: 3))
        sut.fill()
        sut.repo.enqueueFailure(PurchaseError.server)
        await sut.model.recordTapped()
        #expect(sut.model.finishOnDismiss == nil)
    }
}
