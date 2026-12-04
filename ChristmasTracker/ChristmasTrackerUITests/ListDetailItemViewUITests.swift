//
//  ListDetailItemViewUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9 (mock lane, runs in Full; run it per class with `--only ListDetailItemViewUITests`): LST-15 beyond what
//  `ListDetailScreenUITests` pins (Detailed to Compact, persistence across a relaunch): Compact then Gallery, every
//  mode keeps the rows reachable, and the scroll position is kept when the view is switched (the long list, 14 open
//  items, fixture `listScenarios`).
//

import XCTest

final class ListDetailItemViewUITests: ListDetailUITestCase {

    @MainActor
    private func select(_ control: XCUIElement, name: String) {
        XCTAssertTrue(control.waitForExistence(timeout: 10), "\(name) is missing")
        control.tap()
        let selected = NSPredicate(format: "isSelected == true")
        XCTAssertEqual(
            XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: selected, object: control)], timeout: 10),
            .completed, "\(name) is not selected after tapping it"
        )
    }

    @MainActor
    func testItemView_compactThenGalleryKeepEveryRowAndTheScrollPosition() throws {
        let (_, detail) = openList("mock-list-long", fixture: "listScenarios")
        XCTAssertTrue(detail.row(id: "mock-item-long-1").waitForExistence(timeout: 15), "the item rows did not appear")
        XCTAssertTrue(detail.itemViewDetailed.isSelected, "Detailed is not the default item view")

        // A short drag: the screen moves a little and the switch stays on screen.
        let start = detail.app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        let end = detail.app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
        start.press(forDuration: 0.1, thenDragTo: end)
        XCTAssertTrue(detail.itemViewCompact.isHittable, "the switch is off screen after a short scroll")
        XCTAssertFalse(detail.sentence.isHittable, "the screen did not scroll")
        let switchY = detail.itemViewCompact.frame.minY

        select(detail.itemViewCompact, name: "Compact")
        XCTAssertEqual(detail.itemViewCompact.frame.minY, switchY, accuracy: 4, "the scroll position changed after Compact")
        XCTAssertFalse(detail.sentence.isHittable, "the screen jumped to the top after Compact")
        XCTAssertTrue(detail.row(id: "mock-item-long-1").exists && detail.row(id: "mock-item-long-14").exists)
        XCTAssertTrue(detail.rows.allElementsBoundByIndex.contains { $0.isHittable }, "no row is reachable in Compact")

        select(detail.itemViewGallery, name: "Gallery")
        XCTAssertEqual(detail.itemViewGallery.frame.minY, switchY, accuracy: 4, "the scroll position changed after Gallery")
        XCTAssertFalse(detail.sentence.isHittable, "the screen jumped to the top after Gallery")
        // The gallery is a lazy grid: only the cards near the screen exist, so not every id can be asked for.
        XCTAssertGreaterThan(detail.rows.count, 0, "no gallery card exists")
        XCTAssertTrue(detail.rows.allElementsBoundByIndex.contains { $0.isHittable }, "no card is reachable in Gallery")
        XCTAssertFalse(detail.itemViewDetailed.isSelected || detail.itemViewCompact.isSelected, "two views are selected")

        select(detail.itemViewDetailed, name: "Detailed")
        XCTAssertEqual(detail.itemViewDetailed.frame.minY, switchY, accuracy: 4, "the scroll position changed after Detailed")
    }
}
