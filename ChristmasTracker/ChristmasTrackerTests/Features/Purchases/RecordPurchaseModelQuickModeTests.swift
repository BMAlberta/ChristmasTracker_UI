//
//  RecordPurchaseModelQuickModeTests.swift
//  ChristmasTrackerTests
//
//  LST1-8: the quick sheet's mode of RecordPurchaseModel (`asksBeforeOverPurchase: false`). An
//  over-purchase never raises the confirmation dialog state: Record sends at once and the sheet shows
//  an inline note instead. The default mode (Item detail, Add item) keeps the dialog, which the
//  existing prompt tests pin; one case here shows the default is unchanged.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Record purchase model quick mode Tests", .timeLimit(.minutes(1)))
@MainActor
struct RecordPurchaseModelQuickModeTests {

    private func makeSUT(asks: Bool, remaining: Int?) async -> RecordPurchaseModelSUT {
        let base = await makePurchaseServiceSUT()
        let clock = PurchaseTestClock()
        let model = RecordPurchaseModel(
            item: ItemFixtures.item(id: "item-1", quantity: 10, quantityRemaining: remaining),
            context: ItemListContext(capabilities: RecordPurchaseTestCaps.buyer),
            service: base.service,
            now: clock.provider,
            currencyCode: "USD",
            locale: Locale(identifier: "en_US"),
            asksBeforeOverPurchase: asks
        )
        model.input.quantity = 3
        model.input.totalCostText = "25.50"
        return RecordPurchaseModelSUT(model: model, service: base.service, repo: base.repo, manager: base.manager, clock: clock)
    }

    @Test("Quick mode records an over-purchase at once and never raises the dialog state")
    func quickModeRecordsStraightAway() async {
        let sut = await makeSUT(asks: false, remaining: 2)
        sut.repo.enqueue(created: PurchaseFixtures.recordedPurchase(quantity: 3))
        #expect(sut.model.overPurchasePrompt != nil, "the pure prompt still exists; the sheet shows its own note")

        await sut.model.recordTapped()

        #expect(sut.model.isShowingOverPurchasePrompt == false)
        #expect(sut.repo.callCount == 1)
        #expect(sut.repo.calls.first?.draft.quantity == 3)
        #expect(sut.repo.calls.first?.token == nil)
        #expect(sut.model.finish == .recorded(PurchaseFixtures.recordedPurchase(quantity: 3)))
    }

    @Test("Quick mode with nothing open also records at once")
    func quickModeNothingOpen() async {
        let sut = await makeSUT(asks: false, remaining: 0)
        sut.repo.enqueue(created: PurchaseFixtures.recordedPurchase(quantity: 3))

        await sut.model.recordTapped()

        #expect(sut.model.isShowingOverPurchasePrompt == false)
        #expect(sut.repo.callCount == 1)
    }

    @Test("The default mode still waits for the dialog")
    func defaultModeStillAsks() async {
        let sut = await makeSUT(asks: true, remaining: 2)
        sut.repo.enqueue(created: PurchaseFixtures.recordedPurchase(quantity: 3))

        await sut.model.recordTapped()

        #expect(sut.model.isShowingOverPurchasePrompt == true)
        #expect(sut.repo.callCount == 0)
    }

    @Test("Quick mode still takes the server's confirmation step, and Change the amount keeps every value")
    func quickModeKeepsTheBudgetStep() async {
        let sut = await makeSUT(asks: false, remaining: 5)
        sut.model.input.storeName = "Fake Store"
        sut.enqueueConfirmation(token: RecordPurchaseTestToken.first)

        await sut.model.recordTapped()
        #expect(sut.model.panel != nil)
        #expect(sut.repo.callCount == 1)

        sut.model.editDetails()
        #expect(sut.model.panel == nil)
        #expect(sut.model.input.totalCostText == "25.50")
        #expect(sut.model.input.quantity == 3)
        #expect(sut.model.input.storeName == "Fake Store")
        #expect(sut.model.fieldsAreReadOnly == false)
    }
}
