//
//  ListDetailItemsAvailabilityTests.swift
//  ChristmasTrackerTests
//
//  LST1-6c fix round (F1): when the items failed to load and there are no cached items, the list detail must
//  not claim the list is empty (no empty card, no zero-item sentence, no stat cells). A loaded list that fails
//  to refresh keeps its items. Written by the implementer (no isolated test-writer in this fix round).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List detail items availability Tests")
struct ListDetailItemsAvailabilityTests {

    @Test("A load failure with no items is unavailable")
    func failedAndEmpty() {
        #expect(ListDetailItemsAvailability.make(itemsLoadFailed: true, hasItems: false) == .unavailable)
    }

    @Test("A load failure with cached items keeps the items")
    func failedWithItems() {
        #expect(ListDetailItemsAvailability.make(itemsLoadFailed: true, hasItems: true) == .available)
    }

    @Test("No failure is available, empty or not", arguments: [true, false])
    func noFailure(hasItems: Bool) {
        #expect(ListDetailItemsAvailability.make(itemsLoadFailed: false, hasItems: hasItems) == .available)
    }

    @Test("The words")
    func words() {
        #expect(ListDetailItemsAvailability.title == "Items unavailable")
        #expect(ListDetailItemsAvailability.bannerText == "Couldn't load the items.")
    }

    @Test("F3: nothing in the unavailable state says Pull down")
    func noPullDown() {
        let words = [ListDetailItemsAvailability.title, ListDetailItemsAvailability.bannerText]
        for word in words { #expect(!word.localizedCaseInsensitiveContains("pull")) }
    }

    @Test("F3: with no cached items the stale banner text becomes the items text")
    func bannerTextWhenUnavailable() {
        let stale = LoadFailurePolicy.staleDataText
        #expect(ListDetailItemsAvailability.bannerMessage(stale, availability: .unavailable) == "Couldn't load the items.")
    }

    @Test("F3: with cached items (or any other message) the banner text is unchanged")
    func bannerTextOtherwise() {
        let stale = LoadFailurePolicy.staleDataText
        #expect(ListDetailItemsAvailability.bannerMessage(stale, availability: .available) == stale)
        #expect(ListDetailItemsAvailability.bannerMessage("Server trouble.", availability: .unavailable) == "Server trouble.")
    }
}
