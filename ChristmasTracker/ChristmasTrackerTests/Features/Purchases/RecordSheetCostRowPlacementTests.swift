//
//  RecordSheetCostRowPlacementTests.swift
//  ChristmasTrackerTests
//
//  POLISH3-2 (R8): how the Total cost row of the quick Record purchase form is laid out. A pure decision: label,
//  prefix and field on one line at normal sizes, the label stacked above a full-width field at accessibility sizes.
//

import Testing
@testable import ChristmasTracker

@Suite("Record sheet cost row placement Tests")
struct RecordSheetCostRowPlacementTests {

    private func makeSUT(isAccessibilitySize: Bool) -> RecordSheetCostRowPlacement {
        RecordSheetCostRowPlacement(isAccessibilitySize: isAccessibilitySize)
    }

    @Test("A normal text size keeps the cost row on one line")
    func normalSizeIsInline() {
        #expect(makeSUT(isAccessibilitySize: false) == .inline)
    }

    @Test("An accessibility text size stacks the label above the field")
    func accessibilitySizeIsStacked() {
        #expect(makeSUT(isAccessibilitySize: true) == .stacked)
    }

    @Test("The two placements are different")
    func placementsDiffer() {
        #expect(RecordSheetCostRowPlacement.inline != RecordSheetCostRowPlacement.stacked)
    }
}
