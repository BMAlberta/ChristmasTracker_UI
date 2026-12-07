//
//  EditItemFormStateTests.swift
//  ChristmasTrackerTests
//
//  FRM1-5 (spec 04 sections 5.2, 5.3, 7.2; FRM-18, FRM-19, FRM-21): the pure state behind the Edit item form. The same
//  checks as Add in the same order, then "No changes yet" and "Save changes". Only changed fields are sent. A stored
//  link or image link that no longer passes the rules (a legacy http image) is not validated while it is unchanged.
//  Clearing a link or image link that had a value sends an empty string, never nil.
//
//  Assumed interface (Gate 1 leaves the names open; ItemFormField as in AddItemFormStateTests):
//    EditItemFormState(item: ListItem)         initial state is the stored item
//      vars name, description, url, imageUrl, priceText: String; quantity: Int; priority: Int
//      .actionBar: FormActionBarState           readyLabel "Save changes", busyLabel "Saving…"
//      .error(for:), .shownError(for:timing:), .firstFieldWithError   as on Add
//      .isDirty: Bool                           differs from the stored item
//      .makeInput() -> UpdateItemInput?         only changed fields; nil when nothing changed or the form is invalid
//      .priceLabel: String                      "PRICE, EACH"
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("EditItemFormState")
struct EditItemFormStateTests {

    private func makeSUT(item: ListItem = ItemFormFixtures.item()) -> EditItemFormState {
        EditItemFormState(item: item)
    }

    // MARK: Stored values

    @Test("The form starts on the stored values")
    func startsOnStoredValues() {
        let sut = makeSUT()
        #expect(sut.name == "Fake Lamp")
        #expect(sut.description == "A fake lamp")
        #expect(sut.url == "https://example.com/lamp")
        #expect(sut.imageUrl == "https://example.com/lamp.png")
        #expect(sut.priceText == "19.99")
        #expect(sut.quantity == 2)
        #expect(sut.priority == 4)
        #expect(sut.priorityBand == .medium)
        #expect(!sut.isDirty)
        #expect(sut.priceLabel == "PRICE, EACH")
    }

    @Test("A stored item without a link, image link or price starts with empty fields")
    func missingOptionalsAreEmpty() {
        let sut = makeSUT(item: ItemFormFixtures.item(url: nil, imageUrl: nil, price: nil))
        #expect(sut.url == "" && sut.imageUrl == "" && sut.priceText == "")
    }

    // MARK: Action bar

    @Test("Nothing changed reads No changes yet and is dimmed")
    func noChangesYet() {
        let sut = makeSUT()
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
        #expect(sut.actionBar.isDimmed(isBusy: false))
        #expect(sut.actionBar.tap(isBusy: false) == .revealErrors)
        #expect(sut.makeInput() == nil)
    }

    @Test("A change reads Save changes, busy reads Saving…")
    func saveChangesAndBusy() {
        var sut = makeSUT()
        sut.name = "A new name"
        #expect(sut.actionBar.label(isBusy: false) == "Save changes")
        #expect(!sut.actionBar.isDimmed(isBusy: false))
        #expect(sut.actionBar.tap(isBusy: false) == .submit)
        #expect(sut.actionBar.label(isBusy: true) == "Saving…")
        #expect(sut.actionBar.tap(isBusy: true) == .ignore)
    }

    @Test("Padding around an unchanged value is not a change")
    func paddingIsNotAChange() {
        var sut = makeSUT()
        sut.name = "  Fake Lamp  "
        sut.url = " https://example.com/lamp "
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
        #expect(!sut.isDirty)
    }

    @Test("A change that is typed and then undone reads No changes yet again")
    func undoneChange() {
        var sut = makeSUT()
        sut.name = "x"
        sut.name = "Fake Lamp"
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
        #expect(!sut.isDirty)
    }

    @Test("The same checks as Add come first, in the same order, before No changes yet")
    func checksBeforeNoChanges() {
        var sut = makeSUT()
        sut.name = ""
        #expect(sut.actionBar.label(isBusy: false) == "Add a name")
        sut.name = "Fake Lamp"
        sut.description = ""
        #expect(sut.actionBar.label(isBusy: false) == "Add a description")
        sut.description = "A fake lamp"
        sut.url = "ftp://x"
        #expect(sut.actionBar.label(isBusy: false) == "Fix the link")
        sut.url = "https://example.com/lamp"
        sut.imageUrl = "http://x"
        #expect(sut.actionBar.label(isBusy: false) == "Fix the link")
        sut.imageUrl = "https://example.com/lamp.png"
        sut.priceText = "abc"
        #expect(sut.actionBar.label(isBusy: false) == "Fix the price")
        sut.priceText = "19.99"
        sut.name = ItemFormFixtures.text(201)
        #expect(sut.actionBar.label(isBusy: false) == "Shorten the text")
        sut.name = "Fake Lamp"
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
    }

    @Test("Edit never asks for a purchase price")
    func noPurchaseWording() {
        var sut = makeSUT(item: ItemFormFixtures.item(price: nil))
        sut.name = "A new name"
        #expect(sut.actionBar.label(isBusy: false) == "Save changes")
        #expect(sut.error(for: .price) == nil)
    }

    // MARK: Errors and timing

    @Test("Edit shows the same error texts as Add")
    func errorTexts() {
        var sut = makeSUT()
        sut.name = ""
        #expect(sut.error(for: .name) == "Add a name for the item.")
        sut.name = "Fake Lamp"
        sut.description = ""
        #expect(sut.error(for: .description) == "Add a short description so people know what to look for.")
        sut.description = "A fake lamp"
        sut.url = "ftp://x"
        #expect(sut.error(for: .url) == "Enter a web address that starts with http:// or https://.")
        sut.url = "https://example.com/lamp"
        sut.imageUrl = "http://x"
        #expect(sut.error(for: .imageUrl) == "The image address must start with https://.")
        sut.imageUrl = ""
        sut.priceText = "12.345"
        #expect(sut.error(for: .price) == "Enter a price from 0 to 999,999.99 with at most two decimals.")
    }

    @Test("An error shows after a blur or a dimmed tap, never before")
    func timing() {
        var sut = makeSUT()
        sut.name = ""
        var timing = FormErrorTiming<ItemFormField>()
        #expect(sut.shownError(for: .name, timing: timing) == nil)
        timing.blur(.name)
        #expect(sut.shownError(for: .name, timing: timing) == "Add a name for the item.")
        timing.edited(.name)
        #expect(sut.shownError(for: .name, timing: timing) == nil)
        timing.revealAll()
        #expect(sut.firstFieldWithError == .name)
    }

    // MARK: Legacy values (decision 17, FRM-21)

    @Test("A stored legacy http image link that is unchanged shows no error and blocks nothing")
    func legacyImageUnchanged() {
        var sut = makeSUT(item: ItemFormFixtures.item(imageUrl: "http://legacy.example.com/old.png"))
        #expect(sut.error(for: .imageUrl) == nil)
        #expect(sut.firstFieldWithError == nil)
        sut.name = "A new name"
        #expect(sut.actionBar.label(isBusy: false) == "Save changes")
        var timing = FormErrorTiming<ItemFormField>()
        timing.revealAll()
        #expect(sut.shownError(for: .imageUrl, timing: timing) == nil)
    }

    @Test("A stored legacy http image link that is unchanged is not sent")
    func legacyImageNotSent() throws {
        var sut = makeSUT(item: ItemFormFixtures.item(imageUrl: "http://legacy.example.com/old.png"))
        sut.name = "A new name"
        let input = try #require(sut.makeInput())
        #expect(input == UpdateItemInput(name: "A new name"))
        #expect(input.imageUrl == nil)
    }

    @Test("A legacy http image link that is edited to another http link is an error")
    func legacyImageEdited() {
        var sut = makeSUT(item: ItemFormFixtures.item(imageUrl: "http://legacy.example.com/old.png"))
        sut.imageUrl = "http://legacy.example.com/new.png"
        #expect(sut.error(for: .imageUrl) == "The image address must start with https://.")
        #expect(sut.actionBar.label(isBusy: false) == "Fix the link")
        #expect(sut.makeInput() == nil)
    }

    @Test("A legacy http image link can be replaced by an https one, which is sent")
    func legacyImageReplaced() throws {
        var sut = makeSUT(item: ItemFormFixtures.item(imageUrl: "http://legacy.example.com/old.png"))
        sut.imageUrl = "https://example.com/new.png"
        #expect(try #require(sut.makeInput()) == UpdateItemInput(imageUrl: "https://example.com/new.png"))
    }

    // MARK: Only changed fields are sent (one test per field)

    @Test("Only the name is sent when only the name changed (FRM-21)")
    func onlyName() throws {
        var sut = makeSUT()
        sut.name = "  Fake Lamp 2  "
        #expect(try #require(sut.makeInput()) == UpdateItemInput(name: "Fake Lamp 2"))
    }

    @Test("Only the description is sent when only the description changed")
    func onlyDescription() throws {
        var sut = makeSUT()
        sut.description = "A better lamp"
        #expect(try #require(sut.makeInput()) == UpdateItemInput(description: "A better lamp"))
    }

    @Test("Only the link is sent when only the link changed, trimmed")
    func onlyLink() throws {
        var sut = makeSUT()
        sut.url = " https://example.com/other "
        #expect(try #require(sut.makeInput()) == UpdateItemInput(url: "https://example.com/other"))
    }

    @Test("Only the image link is sent when only the image link changed")
    func onlyImageLink() throws {
        var sut = makeSUT()
        sut.imageUrl = "https://example.com/other.png"
        #expect(try #require(sut.makeInput()) == UpdateItemInput(imageUrl: "https://example.com/other.png"))
    }

    @Test("Only the price is sent when only the price changed, as an exact Decimal")
    func onlyPrice() throws {
        var sut = makeSUT()
        sut.priceText = "24.99"
        let input = try #require(sut.makeInput())
        #expect(input == UpdateItemInput(expectedUnitPrice: ItemFixtures.decimal("24.99")))
        #expect(input.expectedUnitPrice == ItemFixtures.decimal("24.99"))
    }

    @Test("A price written with padding but equal is not a change", arguments: ["19.99", " 19.99 ", "19.99\n"])
    func equalPriceIsNotAChange(price: String) {
        var sut = makeSUT()
        sut.priceText = price
        #expect(sut.makeInput() == nil)
        #expect(sut.actionBar.label(isBusy: false) == "No changes yet")
    }

    @Test("Only the quantity is sent when only the quantity changed")
    func onlyQuantity() throws {
        var sut = makeSUT()
        sut.quantity = 5
        #expect(try #require(sut.makeInput()) == UpdateItemInput(quantityRequested: 5))
    }

    @Test("Several changes are sent together and nothing else")
    func severalChanges() throws {
        var sut = makeSUT()
        sut.name = "New"
        sut.quantity = 3
        sut.priceText = "5"
        #expect(try #require(sut.makeInput()) == UpdateItemInput(
            name: "New", expectedUnitPrice: ItemFixtures.decimal("5"), quantityRequested: 3
        ))
    }

    // MARK: Clearing a link

    @Test("Clearing a link that had a value sends an empty string, never nil")
    func clearingLink() throws {
        var sut = makeSUT()
        sut.url = ""
        let input = try #require(sut.makeInput())
        #expect(input.url == "")
        #expect(input == UpdateItemInput(url: ""))
        #expect(sut.actionBar.label(isBusy: false) == "Save changes")
    }

    @Test("Clearing an image link that had a value sends an empty string, never nil")
    func clearingImageLink() throws {
        var sut = makeSUT()
        sut.imageUrl = "   "
        let input = try #require(sut.makeInput())
        #expect(input.imageUrl == "")
        #expect(input == UpdateItemInput(imageUrl: ""))
    }

    @Test("An item that never had a link, left empty, sends no link")
    func neverHadALink() throws {
        var sut = makeSUT(item: ItemFormFixtures.item(url: nil, imageUrl: nil))
        sut.name = "New"
        #expect(try #require(sut.makeInput()) == UpdateItemInput(name: "New"))
    }

    // MARK: Invalid

    @Test("The request is nil while the form is invalid, even with a real change")
    func invalidIsNil() {
        var sut = makeSUT()
        sut.name = "New"
        sut.priceText = "abc"
        #expect(sut.makeInput() == nil)
        #expect(sut.actionBar.isDimmed(isBusy: false))
    }

    // MARK: Dirty

    @Test("Dirty follows any change, including priority band and quantity")
    func dirty() {
        var sut = makeSUT()
        #expect(!sut.isDirty)
        sut.quantity = 3
        #expect(sut.isDirty)
        sut.quantity = 2
        #expect(!sut.isDirty)
        sut.selectPriority(.low)
        #expect(sut.isDirty)
    }
}
