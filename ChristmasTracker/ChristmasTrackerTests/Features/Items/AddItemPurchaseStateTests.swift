//
//  AddItemPurchaseStateTests.swift
//  ChristmasTrackerTests
//
//  FRM1-5 (spec 04 section 6; FRM-14, FRM-15, FRM-16): "I already bought this" on the Add item form. The switch is
//  shown only when `OffListPurchaseOption.isToggleShown`, is on by default, makes the price required and relabels it,
//  adds a summary line, and names the button "Add and record purchase". The shipped two-step flow is kept: the item
//  is created, then the Record purchase sheet opens prefilled with the price and the quantity.
//
//  Assumed interface (on AddItemFormState, see AddItemFormStateTests):
//    var wantsPurchase: Bool                       true at the start
//    .isPurchaseToggleShown: Bool                  OffListPurchaseOption.isToggleShown for the capabilities
//    .isPurchaseRequested: Bool                    the switch is shown and on
//    .priceLabel: String                           "PRICE PAID, EACH" while a purchase is requested, else "PRICE, EACH"
//    .purchaseSummary: String?                     nil unless a purchase is requested
//    .purchaseStartingInput: RecordPurchaseFormInput?   what the Record purchase sheet is prefilled with (nil: no sheet)
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("AddItemFormState purchase")
struct AddItemPurchaseStateTests {

    private func makeSUT(
        capabilities: ListCapabilities = ItemFormFixtures.surpriseAndPurchase,
        price: String = "",
        quantity: Int = 1,
        wantsPurchase: Bool = true
    ) -> AddItemFormState {
        var sut = AddItemFormState(capabilities: capabilities, recipientName: "Dana", locale: ItemFormFixtures.usLocale)
        sut.name = "Fake Gift"
        sut.description = "A fake description"
        sut.priceText = price
        sut.quantity = quantity
        sut.wantsPurchase = wantsPurchase
        return sut
    }

    // MARK: Visibility and default

    @Test("The switch follows OffListPurchaseOption.isToggleShown", arguments: [
        (ItemFormFixtures.surpriseAndPurchase, true), (ItemFormFixtures.surpriseOnly, false),
        (ItemFormFixtures.seesEverything, false), (ItemFormFixtures.ownList, false)
    ])
    func toggleVisibility(capabilities: ListCapabilities, shown: Bool) {
        let sut = makeSUT(capabilities: capabilities)
        #expect(sut.isPurchaseToggleShown == shown)
        let option = OffListPurchaseOption(
            capabilities: capabilities, mode: .add, wantsPurchase: true, priceText: "", quantity: 1
        )
        #expect(sut.isPurchaseToggleShown == option.isToggleShown)
    }

    @Test("The switch is on by default for a surprise")
    func onByDefault() {
        let sut = AddItemFormState(
            capabilities: ItemFormFixtures.surpriseAndPurchase, recipientName: "Dana", locale: ItemFormFixtures.usLocale
        )
        #expect(sut.wantsPurchase)
        #expect(sut.isPurchaseRequested)
    }

    @Test("A switch that is not shown never requests a purchase, whatever wantsPurchase says", arguments: [
        ItemFormFixtures.seesEverything, ItemFormFixtures.ownList, ItemFormFixtures.surpriseOnly
    ])
    func hiddenSwitchRequestsNothing(capabilities: ListCapabilities) {
        let sut = makeSUT(capabilities: capabilities, price: "10", wantsPurchase: true)
        #expect(!sut.isPurchaseRequested)
        #expect(sut.purchaseSummary == nil)
        #expect(sut.purchaseStartingInput == nil)
        #expect(sut.priceLabel == "PRICE, EACH")
    }

    // MARK: Price label and price rule

    @Test("On: PRICE PAID, EACH. Off: PRICE, EACH")
    func priceLabel() {
        #expect(makeSUT(wantsPurchase: true).priceLabel == "PRICE PAID, EACH")
        #expect(makeSUT(wantsPurchase: false).priceLabel == "PRICE, EACH")
    }

    @Test("On with an empty price: the button reads Enter the price you paid and the price carries the required error")
    func priceRequiredWhenOn() {
        let sut = makeSUT(price: "")
        #expect(sut.actionBar.label(isBusy: false) == "Enter the price you paid")
        #expect(sut.actionBar.isDimmed(isBusy: false))
        #expect(sut.actionBar.tap(isBusy: false) == .revealErrors)
        #expect(sut.error(for: .price) == "Enter what you paid so the purchase can be recorded.")
        #expect(sut.firstFieldWithError == .price)
        #expect(sut.makeInput() == nil)
    }

    @Test("On with a blank price is the same as empty", arguments: [" ", "\n"])
    func blankPriceWhenOn(blank: String) {
        #expect(makeSUT(price: blank).actionBar.label(isBusy: false) == "Enter the price you paid")
    }

    @Test("Off with an empty price: no error, the button reads Add surprise gift")
    func priceOptionalWhenOff() {
        let sut = makeSUT(price: "", wantsPurchase: false)
        #expect(sut.error(for: .price) == nil)
        #expect(sut.actionBar.label(isBusy: false) == "Add surprise gift")
        #expect(sut.makeInput() != nil)
    }

    @Test("On with a bad price reads Fix the price, not Enter the price you paid")
    func badPriceWhenOn() {
        #expect(makeSUT(price: "abc").actionBar.label(isBusy: false) == "Fix the price")
        #expect(makeSUT(price: "12.345").actionBar.label(isBusy: false) == "Fix the price")
    }

    @Test("On with a price: the button reads Add and record purchase and busy still reads Adding item…")
    func readyWhenOn() {
        let sut = makeSUT(price: "24.99")
        #expect(sut.actionBar.label(isBusy: false) == "Add and record purchase")
        #expect(!sut.actionBar.isDimmed(isBusy: false))
        #expect(sut.actionBar.tap(isBusy: false) == .submit)
        #expect(sut.actionBar.label(isBusy: true) == "Adding item…")
    }

    // MARK: Summary line

    @Test("The summary names the quantity, the price and the total")
    func summary() {
        #expect(makeSUT(price: "24.99", quantity: 2).purchaseSummary == "Records 2 × $24.99, $49.98 in total.")
    }

    @Test("The summary asks for the price while it is empty")
    func summaryWhileEmpty() {
        #expect(makeSUT(price: "").purchaseSummary == "Enter the price to record the purchase.")
    }

    @Test("The summary follows the quantity")
    func summaryFollowsQuantity() {
        #expect(makeSUT(price: "24.99", quantity: 3).purchaseSummary == "Records 3 × $24.99, $74.97 in total.")
    }

    @Test("Off: no summary line")
    func noSummaryWhenOff() {
        #expect(makeSUT(price: "24.99", wantsPurchase: false).purchaseSummary == nil)
    }

    // MARK: The two-step flow

    @Test("The Record purchase sheet is prefilled with the quantity and the total (price times quantity)")
    func startingInput() throws {
        let input = try #require(makeSUT(price: "24.99", quantity: 2).purchaseStartingInput)
        #expect(input.quantity == 2)
        #expect(input.totalCostText == "49.98")
    }

    @Test("A price over the budget still prefills the sheet; the budget check is the sheet's job (FRM-15)")
    func overBudgetStillPrefills() throws {
        let sut = makeSUT(price: "400", quantity: 2)
        #expect(sut.actionBar.label(isBusy: false) == "Add and record purchase")
        let input = try #require(sut.purchaseStartingInput)
        #expect(input.totalCostText == "800.00")
    }

    @Test("No sheet while the switch is off or the price is missing")
    func noSheet() {
        #expect(makeSUT(price: "24.99", wantsPurchase: false).purchaseStartingInput == nil)
        #expect(makeSUT(price: "").purchaseStartingInput == nil)
    }

    @Test("The item request is the same whether or not a purchase follows, and carries the price")
    func itemRequestIsUnaffected() throws {
        let on = try #require(makeSUT(price: "24.99", quantity: 2, wantsPurchase: true).makeInput())
        let off = try #require(makeSUT(price: "24.99", quantity: 2, wantsPurchase: false).makeInput())
        #expect(on == off)
        #expect(on.expectedUnitPrice == ItemFixtures.decimal("24.99"))
        #expect(on.quantityRequested == 2)
    }

    @Test("A failed create keeps the form and the same request, and attempts no purchase (FRM-17)")
    func failedCreateAttemptsNoPurchase() throws {
        var step = OffListPurchaseStep.idle
        let sut = makeSUT(price: "24.99", quantity: 2)
        let first = try #require(sut.makeInput())
        let began = step.beginCreate()
        #expect(began)
        step.createFailed()
        #expect(step == .idle)
        #expect(step.pendingItem == nil)
        #expect(try #require(sut.makeInput()) == first)
        #expect(sut.purchaseStartingInput != nil)
        let retried = step.beginCreate()
        #expect(retried, "a retry is allowed after a failure")
    }

    @Test("After the item exists a second create is refused, so nothing is sent twice (FRM-17)")
    func noSecondCreate() {
        var step = OffListPurchaseStep.idle
        let first = step.beginCreate()
        let whileCreating = step.beginCreate()
        #expect(first)
        #expect(!whileCreating, "a second tap while creating")
        step.createSucceeded(ItemFormFixtures.item(), opensPurchase: true)
        let afterCreate = step.beginCreate()
        #expect(!afterCreate, "a second create while the Record purchase sheet is up")
    }
}
