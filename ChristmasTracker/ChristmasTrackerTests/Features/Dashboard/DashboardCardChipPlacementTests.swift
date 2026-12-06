//
//  DashboardCardChipPlacementTests.swift
//  ChristmasTrackerTests
//
//  POLISH3-1 (R7): where the tag chip of the Detailed dashboard card sits. A pure decision: top right (trailing) at
//  normal sizes, below the name and list title (stacked) at accessibility sizes.
//

import Testing
@testable import ChristmasTracker

@Suite("Dashboard card chip placement Tests")
struct DashboardCardChipPlacementTests {

    private func makeSUT(isAccessibilitySize: Bool) -> DashboardCardChipPlacement {
        DashboardCardChipPlacement(isAccessibilitySize: isAccessibilitySize)
    }

    @Test("A normal text size keeps the chip trailing")
    func normalSizeIsTrailing() {
        #expect(makeSUT(isAccessibilitySize: false) == .trailing)
    }

    @Test("An accessibility text size stacks the chip below the name and title")
    func accessibilitySizeIsStacked() {
        #expect(makeSUT(isAccessibilitySize: true) == .stacked)
    }

    @Test("The two placements are different")
    func placementsDiffer() {
        #expect(DashboardCardChipPlacement.trailing != DashboardCardChipPlacement.stacked)
    }
}
