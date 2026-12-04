//
//  ListDetailPrivacyUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9 (mock lane, runs in Full; run it per class with `--only ListDetailPrivacyUITests`): LST-21, the privacy
//  scan of the REAL screen for the three blind views (recipient, viewer, blind co-owner). The scan asks the
//  whole accessibility tree for ANY element, of any type, whose label, identifier or title contains a purchase
//  state, spend, who-bought or surprise word, or whose identifier is a `.buy`, `.pill`, `list.stat.*` or sighted
//  group one. A positive control on a sighted list proves the scan can find things.
//

import XCTest

final class ListDetailPrivacyUITests: ListDetailUITestCase {

    /// Words that only the sighted view may show (state, spend, who bought, surprise).
    private let banned = [
        "bought", "purchased", "wrapped", "gifted", "surprise", "available", "spent", "by you", "record purchase"
    ]

    @MainActor
    private func assertNoLeaks(_ detail: ListDetailScreen, firstRow: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(
            detail.row(id: firstRow).waitForExistence(timeout: 15), "the item rows did not appear (the scan would be vacuous)",
            file: file, line: line
        )
        XCTAssertTrue(detail.sentence.exists, "list.sentence is missing", file: file, line: line)
        // Build every lazy row before the scan.
        detail.app.swipeUp()
        let leaks = detail.privacyLeaks(words: banned)
        XCTAssertEqual(leaks, [], "elements that leak purchase state, spend or surprises", file: file, line: line)
        XCTAssertEqual(detail.retiredElements.count, 0, "an identifier of the old screen is shown", file: file, line: line)
    }

    @MainActor
    func testLST21_recipient_nothingInTheTreeSaysWhatWasBoughtSpentOrASurprise() throws {
        let (_, detail) = openList("mock-list-self")
        assertNoLeaks(detail, firstRow: "mock-item-self-1")
        XCTAssertTrue(detail.group("items").exists, "the flat group is missing")
    }

    @MainActor
    func testLST21_viewer_nothingInTheTreeSaysWhatWasBoughtSpentOrASurprise() throws {
        let (_, detail) = openList("mock-list-viewer", fixture: "allListScenarios")
        assertNoLeaks(detail, firstRow: "mock-item-viewer-1")
        XCTAssertTrue(detail.group("items").exists, "the flat group is missing")
    }

    @MainActor
    func testLST21_blindCoOwner_nothingInTheTreeSaysWhatWasBoughtSpentOrASurprise() throws {
        let (_, detail) = openList("mock-list-coowner", fixture: "allListScenarios")
        assertNoLeaks(detail, firstRow: "mock-item-coowner-1")
        XCTAssertFalse(detail.row(id: "mock-item-coowner-2").exists, "the surprise item is shown to a blind co-owner")
        XCTAssertTrue(detail.sentence.label.contains("Add items to"), "sentence: \(detail.sentence.label)")
    }

    @MainActor
    func testLST21_positiveControl_aSightedListDoesShowWhatTheScanLooksFor() throws {
        let (_, detail) = openList("mock-list-child")
        XCTAssertTrue(detail.row(id: "mock-item-child-3").waitForExistence(timeout: 15), "the item rows did not appear")
        let leaks = detail.privacyLeaks(words: banned)
        XCTAssertGreaterThan(leaks.count, 5, "the scan found almost nothing on a sighted list: \(leaks)")
        XCTAssertTrue(leaks.contains { $0.contains("list.stat.") }, "the scan missed the stat cells")
        XCTAssertTrue(leaks.contains { $0.contains(".buy") }, "the scan missed the Buy buttons")
    }
}
