//
//  ItemFormHeaderTests.swift
//  ChristmasTrackerTests
//
//  FRM1-5 (spec 04 sections 5.1, 8; FRM-12, FRM-13, FRM-14, FRM-22): the header sentences of the Add item and Edit item
//  forms. The chip and the surprise sentence are shown only to a caller who may know the item is hidden; the recipient
//  on their own list sees no wording about hidden items anywhere (FRM-13, FRM-22).
//
//  Assumed interface (Gate 1 leaves the names open):
//    ItemFormHeader: Equatable, Sendable   { title, headline, supporting: String; chip: String? }
//    AddItemFormState(capabilities:recipientName:locale:).header: ItemFormHeader
//    EditItemFormState(item: ListItem).header: ItemFormHeader
//    The chip is "Surprise · NAME won't see this"; NAME is `recipientName` as given (the form does not rewrite it).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Item form header")
struct ItemFormHeaderTests {

    private func makeAdd(_ capabilities: ListCapabilities, recipientName: String = "Dana") -> AddItemFormState {
        AddItemFormState(capabilities: capabilities, recipientName: recipientName, locale: ItemFormFixtures.usLocale)
    }

    /// Every word the header can show.
    private func words(_ header: ItemFormHeader) -> [String] {
        [header.title, header.headline, header.supporting] + (header.chip.map { [$0] } ?? [])
    }

    @Test("Add, the caller sees everything (not a surprise): sentence one, no chip")
    func addSeesEverything() {
        let header = makeAdd(ItemFormFixtures.seesEverything).header
        #expect(header.title == "Add an item")
        #expect(header.headline == "What would you like to add?")
        #expect(header.supporting == "Name and description are all it needs.")
        #expect(header.chip == nil)
    }

    @Test("Add on your own list: sentence one, no chip, and no word about hidden items (FRM-13)")
    func addOnOwnList() {
        let header = makeAdd(ItemFormFixtures.ownList).header
        #expect(header.headline == "What would you like to add?")
        #expect(header.supporting == "Name and description are all it needs.")
        #expect(header.chip == nil)
        for word in words(header) {
            for forbidden in ["surprise", "hidden", "won't see", "can't see", "secret"] {
                #expect(!word.localizedLowercase.contains(forbidden), "\"\(word)\" mentions \(forbidden)")
            }
        }
    }

    @Test("Add a surprise: the chip names the recipient and the sentence says others can see it")
    func addSurprise() {
        let header = makeAdd(ItemFormFixtures.surpriseAndPurchase, recipientName: "Dana").header
        #expect(header.title == "Add an item")
        #expect(header.chip == "Surprise · Dana won't see this")
        #expect(header.headline == "Add a surprise gift")
        #expect(header.supporting == "Other family members can see it.")
    }

    @Test("A surprise without purchase rights has the same header")
    func addSurpriseWithoutPurchase() {
        let header = makeAdd(ItemFormFixtures.surpriseOnly, recipientName: "Dana").header
        #expect(header.chip == "Surprise · Dana won't see this")
        #expect(header.headline == "Add a surprise gift")
    }

    @Test("The chip uses the name it is given, as stored")
    func chipNameIsAsGiven() {
        #expect(makeAdd(ItemFormFixtures.surpriseOnly, recipientName: "Tommy").header.chip == "Surprise · Tommy won't see this")
    }

    @Test("Edit: Update the details, only the fields you change are saved")
    func edit() {
        let header = EditItemFormState(item: ItemFormFixtures.item()).header
        #expect(header.title == "Edit item")
        #expect(header.headline == "Update the details")
        #expect(header.supporting == "Only the fields you change are saved.")
        #expect(header.chip == nil)
    }

    @Test("Edit your own surprise: the same form, no extra wording (FRM-22)")
    func editOwnSurprise() {
        let header = EditItemFormState(item: ItemFormFixtures.item(offList: true)).header
        #expect(header == EditItemFormState(item: ItemFormFixtures.item(offList: false)).header)
        for word in words(header) {
            for forbidden in ["surprise", "hidden", "won't see"] {
                #expect(!word.localizedLowercase.contains(forbidden), "\"\(word)\" mentions \(forbidden)")
            }
        }
    }
}
