//
//  ItemImageStatusRowStateTests.swift
//  ChristmasTrackerTests
//
//  FRM1-5 (spec 04 section 7.3; FRM-20): which of the three image row states (Looking, Found, None) the form shows,
//  derived from the link-preview fill state. The lookup rules themselves (once per committed link, a typed image link
//  is never overwritten) are pinned by ItemImageFillStateTests and are only repeated here as they show in the row.
//  The row names the host of the page link only, never the full link.
//
//  Assumed interface:
//    ItemImageFillState.statusRow(url: String, imageUrl: String) -> ItemImageStatusState
//      .looking                      a lookup is in flight
//      .found(.typedImageLink)       the image text is non-blank and was typed (or stored)
//      .foundOnPage(link:)           the image text was filled by a lookup of that page link
//      .none(.lookupFoundNothing)    a lookup finished and found nothing
//      .none(.noLink)                no lookup has run and there is no picture
//    ItemFormCopy.findPictureTitle == "Find a picture"   the Edit action that replaces "Add image" (same lookup)
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Item image status row state")
struct ItemImageStatusRowStateTests {

    private static let page = "https://shop.example.test/p/1?token=secret"
    private static let image = "https://images.example.test/a.jpg"

    private func makeSUT(mode: ItemFormMode = .add, initialImageUrl: String = "") -> ItemImageFillState {
        ItemImageFillState(mode: mode, initialImageUrl: initialImageUrl)
    }

    @Test("A new form with no link shows None with the add-a-link line")
    func noLink() {
        let state = makeSUT().statusRow(url: "", imageUrl: "")
        #expect(state == ItemImageStatusState.none(.noLink))
        #expect(state.title == "No picture")
        #expect(state.detail == "Add a link and we'll look for one.")
    }

    @Test("While a lookup runs the row shows Looking")
    func looking() {
        var sut = makeSUT()
        let lookup = sut.urlEditingFinished(url: Self.page, imageUrl: "")
        #expect(lookup != nil)
        let state = sut.statusRow(url: Self.page, imageUrl: "")
        #expect(state == .looking)
        #expect(state.title == "Looking for a picture…")
        #expect(state.detail == "You can keep going while we look.")
    }

    @Test("A found picture shows Found and names the host only")
    func foundOnPage() throws {
        var sut = makeSUT()
        let started = sut.urlEditingFinished(url: Self.page, imageUrl: "")
        let lookup = try #require(started)
        let filled = sut.lookupFinished(lookup, result: Self.image, url: Self.page, imageUrl: "")
        #expect(filled == Self.image)
        let state = sut.statusRow(url: Self.page, imageUrl: Self.image)
        #expect(state == .foundOnPage(link: Self.page))
        #expect(state.title == "Found a picture")
        #expect(state.detail == "From shop.example.test.")
        #expect(!state.accessibilityLabel.contains("token"))
        #expect(!state.accessibilityLabel.contains("/p/1"))
    }

    @Test("A lookup that finds nothing shows None with the item-still-saves line, not an error")
    func lookupFoundNothing() throws {
        var sut = makeSUT()
        let started = sut.urlEditingFinished(url: Self.page, imageUrl: "")
        let lookup = try #require(started)
        let filled = sut.lookupFinished(lookup, result: nil, url: Self.page, imageUrl: "")
        #expect(filled == nil)
        let state = sut.statusRow(url: Self.page, imageUrl: "")
        #expect(state == ItemImageStatusState.none(.lookupFoundNothing))
        #expect(state.detail == "We couldn't find one on that page. The item still saves.")
    }

    @Test("A typed image link shows Found, using your image link, and no lookup starts (FRM-20)")
    func typedImageLink() {
        var sut = makeSUT()
        sut.imageTextChanged(to: Self.image)
        let lookup = sut.urlEditingFinished(url: Self.page, imageUrl: Self.image)
        #expect(lookup == nil)
        let state = sut.statusRow(url: Self.page, imageUrl: Self.image)
        #expect(state == .found(.typedImageLink))
        #expect(state.detail == "Using your image link.")
    }

    @Test("An image link typed while a lookup runs wins: the lookup is dropped and the row shows the typed link")
    func typedWhileLooking() throws {
        var sut = makeSUT()
        let started = sut.urlEditingFinished(url: Self.page, imageUrl: "")
        let lookup = try #require(started)
        sut.imageTextChanged(to: "https://images.example.test/mine.jpg")
        let filled = sut.lookupFinished(
            lookup, result: Self.image, url: Self.page, imageUrl: "https://images.example.test/mine.jpg"
        )
        #expect(filled == nil)
        #expect(sut.statusRow(url: Self.page, imageUrl: "https://images.example.test/mine.jpg") == .found(.typedImageLink))
    }

    @Test("A stored image on Edit opens as Found, using your image link")
    func storedImageOnEdit() {
        let sut = makeSUT(mode: .edit(savedUrl: Self.page), initialImageUrl: Self.image)
        #expect(sut.statusRow(url: Self.page, imageUrl: Self.image) == .found(.typedImageLink))
    }

    @Test("A link with no picture on Edit offers Find a picture; no link or a picture does not")
    func editLinkWithoutPicture() {
        let sut = makeSUT(mode: .edit(savedUrl: Self.page))
        #expect(sut.addImageVisible(url: Self.page, imageUrl: ""))
        #expect(!sut.addImageVisible(url: "", imageUrl: ""))
        #expect(!sut.addImageVisible(url: Self.page, imageUrl: Self.image))
    }

    @Test("The Edit action is called Find a picture")
    func findPictureCopy() {
        #expect(ItemFormCopy.findPictureTitle == "Find a picture")
    }

    @Test("The row never holds the link: every state's words are free of the page and image links")
    func neverTheFullLink() throws {
        var sut = makeSUT()
        let started = sut.urlEditingFinished(url: Self.page, imageUrl: "")
        let lookup = try #require(started)
        _ = sut.lookupFinished(lookup, result: Self.image, url: Self.page, imageUrl: "")
        let states = [
            sut.statusRow(url: Self.page, imageUrl: Self.image),
            makeSUT().statusRow(url: Self.page, imageUrl: ""),
            ItemImageStatusState.looking
        ]
        for state in states {
            #expect(!state.accessibilityLabel.contains("https://"))
            #expect(!state.accessibilityLabel.contains("secret"))
        }
    }
}
