//
//  DashboardCardChipPlacementScanTests.swift
//  ChristmasTrackerTests
//
//  POLISH3-1 (R7): text-scan pins of the wiring of DashboardCardChipPlacement in the Detailed dashboard card: the size
//  class is read through the pure type, the view switches on both placements, and the tag identifier stays.
//  Comments are stripped; string contents are blanked in `bare`.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard card chip placement scan Tests")
struct DashboardCardChipPlacementScanTests {

    private typealias Scan = PurchaseScreenScan

    private static let cardPath = "Features/Dashboard/Components/DashboardCardView.swift"

    private func source(file: String = #filePath) throws -> ScreenSource {
        let tree = try #require(ItemSourceTree.load(from: file), "Could not find the app source folder")
        return try #require(Scan.load(Self.cardPath, tree: tree), "\(Self.cardPath) is missing")
    }

    @Test("The size class is read from dynamicTypeSize.isAccessibilitySize through DashboardCardChipPlacement")
    func placementIsReadThroughThePureType() throws {
        let code = try source().bare
        #expect(code.contains("dynamicTypeSize"), "the card does not read dynamicTypeSize")
        #expect(code.contains("isAccessibilitySize"), "isAccessibilitySize is not read")
        #expect(code.contains("DashboardCardChipPlacement(isAccessibilitySize:"), "the placement type is not used")
    }

    @Test("The card handles both placements")
    func viewSwitchesOnBothPlacements() throws {
        let code = try source().bare
        #expect(code.contains(".trailing"), "the view does not handle .trailing")
        #expect(code.contains(".stacked"), "the view does not handle .stacked")
    }

    @Test("The tag keeps its identifier")
    func tagIdentifierStays() throws {
        let code = try source().code
        #expect(code.contains("\"dashboard.tag\""))
    }
}
