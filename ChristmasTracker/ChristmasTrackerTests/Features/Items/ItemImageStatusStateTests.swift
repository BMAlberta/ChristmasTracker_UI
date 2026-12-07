//
//  ItemImageStatusStateTests.swift
//  ChristmasTrackerTests
//
//  FRM1-1 (spec 04 section 7.3): the image status row states, their words, and the host extraction that never
//  exposes the full link.
//

import Testing
@testable import ChristmasTracker

@Suite("Item image status state")
struct ItemImageStatusStateTests {

    @Test("Looking")
    func looking() {
        let state = ItemImageStatusState.looking
        #expect(state.title == "Looking for a picture…")
        #expect(state.detail == "You can keep going while we look.")
    }

    @Test("Found on a page names the host only")
    func foundOnPage() {
        let state = ItemImageStatusState.foundOnPage(link: "https://www.Example.com/products/mug?id=42&token=secret#top")
        #expect(state.title == "Found a picture")
        #expect(state.detail == "From www.example.com.")
    }

    @Test("Found from the typed image link")
    func foundTyped() {
        let state = ItemImageStatusState.found(.typedImageLink)
        #expect(state.title == "Found a picture")
        #expect(state.detail == "Using your image link.")
    }

    @Test("None, with and without a link")
    func none() {
        #expect(ItemImageStatusState.none(.lookupFoundNothing).title == "No picture")
        #expect(ItemImageStatusState.none(.lookupFoundNothing).detail
            == "We couldn't find one on that page. The item still saves.")
        #expect(ItemImageStatusState.none(.noLink).title == "No picture")
        #expect(ItemImageStatusState.none(.noLink).detail == "Add a link and we'll look for one.")
    }

    @Test("Host extraction keeps the host only", arguments: [
        ("https://example.com/a/b?c=d#e", "example.com"),
        ("http://Shop.Example.COM:8080/x", "shop.example.com"),
        ("https://user:pass@example.com/secret", "example.com"),
        ("https://example.com.", "example.com")
    ])
    func hostExtraction(link: String, expected: String) {
        #expect(ItemImageStatusState.host(fromLink: link) == expected)
    }

    @Test("Host extraction refuses what is not a web link", arguments: [
        "", "   ", "example.com", "ftp://example.com/x", "not a link", "https://", "javascript:alert(1)"
    ])
    func hostRefused(link: String) {
        #expect(ItemImageStatusState.host(fromLink: link) == nil)
    }

    @Test("No state or its words ever contain the path, query, userinfo or the full link")
    func neverExposesTheLink() {
        let link = "https://user:pass@example.com/private/path?token=secret"
        let state = ItemImageStatusState.foundOnPage(link: link)
        let texts = [state.title, state.detail ?? "", state.accessibilityLabel, "\(state)"]
        for text in texts {
            for leaked in ["private", "token", "secret", "user", "pass", "https://", "/path"] {
                #expect(!text.contains(leaked), "\(text) leaks \(leaked)")
            }
        }
    }

    @Test("A page link with no usable host reads as a found picture without a source line")
    func foundWithoutHost() {
        let state = ItemImageStatusState.foundOnPage(link: "garbage")
        #expect(state.title == "Found a picture")
        #expect(state.detail == nil)
    }

    @Test("The accessibility label joins the title and the detail, and the identifier is item.imageStatus")
    func accessibility() {
        #expect(ItemImageStatusState.looking.accessibilityLabel
            == "Looking for a picture… You can keep going while we look.")
        #expect(ItemImageStatusState.imageStatusIdentifier == "item.imageStatus")
    }
}
