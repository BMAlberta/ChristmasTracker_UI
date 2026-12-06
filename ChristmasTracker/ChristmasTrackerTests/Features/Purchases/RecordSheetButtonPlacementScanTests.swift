//
//  RecordSheetButtonPlacementScanTests.swift
//  ChristmasTrackerTests
//
//  POLISH2-1 (R2): text-scan pins of the wiring of RecordSheetButtonPlacement in the quick record-purchase sheet and
//  form: the size class is read through the pure type, the cost row is scrolled into view with a ScrollViewReader
//  proxy and a stable anchor id (no numeric offsets), interactive dismissal is only disabled while submitting, and the
//  two button identifiers stay. Comments are stripped; string contents are blanked in `bare`.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Record sheet button placement scan Tests")
struct RecordSheetButtonPlacementScanTests {

    private typealias Scan = PurchaseScreenScan

    private static let sheetPath = "Features/Purchases/Views/RecordPurchaseQuickSheet.swift"
    private static let formPath = "Features/Purchases/Views/RecordPurchaseQuickForm.swift"

    private func source(_ path: String, file: String = #filePath) throws -> ScreenSource {
        let tree = try #require(ItemSourceTree.load(from: file), "Could not find the app source folder")
        return try #require(Scan.load(path, tree: tree), "\(path) is missing")
    }

    private func combined(_ keyPath: KeyPath<ScreenSource, String>) throws -> String {
        try [Self.sheetPath, Self.formPath].map { try source($0)[keyPath: keyPath] }.joined(separator: "\n")
    }

    @Test("The size class is read from dynamicTypeSize.isAccessibilitySize through RecordSheetButtonPlacement")
    func placementIsReadThroughThePureType() throws {
        let code = try combined(\.bare)
        #expect(code.contains("dynamicTypeSize"), "the sheet or form does not read dynamicTypeSize")
        #expect(code.contains("isAccessibilitySize"), "isAccessibilitySize is not read")
        #expect(code.contains("RecordSheetButtonPlacement(isAccessibilitySize:"), "the placement type is not used")
        #expect(code.contains(".inScroll") || code.contains(".pinned"), "the view does not switch on the placement")
    }

    @Test("The cost row is revealed with a ScrollViewReader proxy and a stable anchor id, not numeric offsets")
    func scrollsToAStableAnchor() throws {
        let code = try combined(\.bare)
        #expect(code.contains("ScrollViewReader"), "no ScrollViewReader")
        #expect(code.contains(".scrollTo("), "no scrollTo")
        #expect(code.contains(".id("), "the anchor has no id")
        let numeric = (try? ItemSourceScan.matchingLines(#"scrollTo\([^)]*\b\d"#, in: code)) ?? [-1]
        #expect(numeric.isEmpty, "scrollTo uses a number at \(numeric)")
        for banned in ["contentOffset", "scrollPosition(y", "ScrollTarget"] {
            #expect(!code.contains(banned), "\(banned) is a fixed offset mechanism")
        }
    }

    @Test("Interactive dismissal is disabled only while submitting, never for accessibility sizes")
    func dismissalIsOnlyDisabledWhileSubmitting() throws {
        let sheet = try source(Self.sheetPath)
        #expect(sheet.bare.contains(".interactiveDismissDisabled(model.isSubmitting)"))
        for file in [try source(Self.sheetPath), try source(Self.formPath)] {
            let lines = file.bare.components(separatedBy: "\n").filter { $0.contains("interactiveDismissDisabled") }
            for line in lines {
                #expect(!line.contains("isAccessibilitySize") && !line.contains("placement") && !line.contains("Placement"),
                        "\(file.path): \(line)")
            }
        }
    }

    @Test("Record purchase and Cancel keep their identifiers")
    func buttonIdentifiersStay() throws {
        let code = try combined(\.code)
        #expect(code.contains("\"buy.submit\""))
        #expect(code.contains("\"buy.cancel\""))
    }
}
