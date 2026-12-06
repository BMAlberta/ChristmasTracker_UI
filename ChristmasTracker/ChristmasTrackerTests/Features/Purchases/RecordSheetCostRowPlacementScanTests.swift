//
//  RecordSheetCostRowPlacementScanTests.swift
//  ChristmasTrackerTests
//
//  POLISH3-2 (R8): text-scan pins of the wiring of RecordSheetCostRowPlacement in the quick record-purchase form:
//  the size class is read through the pure type, the view switches on both placements, and the cost identifiers
//  stay. Comments are stripped; string contents are blanked in `bare`.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Record sheet cost row placement scan Tests")
struct RecordSheetCostRowPlacementScanTests {

    private typealias Scan = PurchaseScreenScan

    private static let formPath = "Features/Purchases/Views/RecordPurchaseQuickForm.swift"

    private func source(_ path: String, file: String = #filePath) throws -> ScreenSource {
        let tree = try #require(ItemSourceTree.load(from: file), "Could not find the app source folder")
        return try #require(Scan.load(path, tree: tree), "\(path) is missing")
    }

    @Test("The size class is read from dynamicTypeSize.isAccessibilitySize through RecordSheetCostRowPlacement")
    func placementIsReadThroughThePureType() throws {
        let code = try source(Self.formPath).bare
        #expect(code.contains("dynamicTypeSize"), "the form does not read dynamicTypeSize")
        #expect(code.contains("isAccessibilitySize"), "isAccessibilitySize is not read")
        #expect(code.contains("RecordSheetCostRowPlacement(isAccessibilitySize:"), "the placement type is not used")
    }

    @Test("The form switches on both the inline and the stacked placement")
    func formSwitchesOnBothPlacements() throws {
        let code = try source(Self.formPath).bare
        #expect(code.contains(".inline"), "the form does not handle .inline")
        #expect(code.contains(".stacked"), "the form does not handle .stacked")
    }

    @Test("The cost field and its error keep their identifiers")
    func costIdentifiersStay() throws {
        let code = try source(Self.formPath).code
        #expect(code.contains("\"buy.cost\""))
        #expect(code.contains("\"buy.cost.error\""))
    }
}
