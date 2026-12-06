//
//  RecordSheetButtonPlacementTests.swift
//  ChristmasTrackerTests
//
//  POLISH2-1 (R2): where the Record purchase and Cancel buttons of the quick sheet's form step sit. A pure decision:
//  pinned under the scroll content at normal sizes, last in the scroll content at accessibility sizes.
//

import Testing
@testable import ChristmasTracker

@Suite("Record sheet button placement Tests")
struct RecordSheetButtonPlacementTests {

    private func makeSUT(isAccessibilitySize: Bool) -> RecordSheetButtonPlacement {
        RecordSheetButtonPlacement(isAccessibilitySize: isAccessibilitySize)
    }

    @Test("A normal text size keeps the buttons pinned")
    func normalSizeIsPinned() {
        #expect(makeSUT(isAccessibilitySize: false) == .pinned)
    }

    @Test("An accessibility text size puts the buttons in the scroll content")
    func accessibilitySizeIsInScroll() {
        #expect(makeSUT(isAccessibilitySize: true) == .inScroll)
    }

    @Test("The two placements are different")
    func placementsDiffer() {
        #expect(RecordSheetButtonPlacement.pinned != RecordSheetButtonPlacement.inScroll)
    }
}
