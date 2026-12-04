//
//  ListDetailItemsAvailabilityTests.swift
//  ChristmasTrackerTests
//
//  LST1-6c fix round (F1): when the items failed to load and there are no cached items, the list detail must
//  not claim the list is empty (no empty card, no zero-item sentence, no stat cells). A loaded list that fails
//  to refresh keeps its items. Written by the implementer (no isolated test-writer in this fix round).
//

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
        #expect(ListDetailItemsAvailability.message == "Pull down to try again.")
    }
}
