//
//  DestructiveSheetDetentsTests.swift
//  ChristmasTrackerTests
//
//  POLISH2-3 (R4): the destructive confirmation sheet fits its measured content at normal sizes and keeps the
//  medium and large detents at accessibility sizes (where it scrolls).
//

import Foundation
import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("Destructive sheet detents Tests")
struct DestructiveSheetDetentsTests {

    @Test("R4: a measured height at a normal size gives one height detent")
    func fitsContent() {
        #expect(DestructiveSheetDetents.detents(measuredHeight: 312, isAccessibilitySize: false) == [.height(312)])
    }

    @Test("R4: before measuring, the sheet keeps the medium and large detents")
    func beforeMeasure() {
        #expect(DestructiveSheetDetents.detents(measuredHeight: nil, isAccessibilitySize: false) == [.medium, .large])
        #expect(DestructiveSheetDetents.detents(measuredHeight: 0, isAccessibilitySize: false) == [.medium, .large])
    }

    @Test("R4: at accessibility sizes the detents are today's, whatever was measured")
    func accessibility() {
        #expect(DestructiveSheetDetents.detents(measuredHeight: 900, isAccessibilitySize: true) == [.medium, .large])
        #expect(DestructiveSheetDetents.detents(measuredHeight: nil, isAccessibilitySize: true) == [.medium, .large])
    }

    @Test("R4: the sheet measures its content and has no magic detent number")
    func sourceScan() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = ItemSourceScan.codeOnly(
            try #require(tree.source("DesignSystem/Components/DestructiveConfirmationSheet.swift")))
        #expect(source.contains("onGeometryChange"))
        #expect(source.contains("DestructiveSheetDetents.detents("))
        #expect(source.contains("isAccessibilitySize"))
        #expect(try ItemSourceScan.matchingLines(#"\.height\(\s*\d|\.fraction\(|\.height\(\s*[A-Za-z]*\s*\*"#, in: source).isEmpty)
    }
}
