//
//  DashboardScrollKeptUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S5 (mock lane, red until S5): spec 01 section 5, "Scroll position is kept when switching".
//  Spec spoke of it but nothing tested it. Fixture `dashStress` (every section) is taller than the screen
//  in Detailed. The test scrolls the page by a small, measured amount (the switch stays on screen),
//  switches the density, and checks that the SHOPPING FOR section label did not move: a view rebuilt with
//  a new identity, or a reload, would jump back to the top (about the scrolled amount).
//
//  Measure, not guess: the scrolled amount is read from the section label's frame before and after the
//  drag, and the test requires that the drag really moved the page (otherwise it would be vacuous).
//  Tolerance: 2pt. Waits are on the switch's selected state; there is no fixed sleep.
//

import XCTest

final class DashboardScrollKeptUITests: DashboardUITestCase {

    /// Drags the page up by about `points` and waits until the section label has really moved.
    @MainActor
    private func scrollPage(_ home: DashboardHomeScreen, by points: CGFloat) -> CGFloat? {
        let before = home.sectionShopping.frame.minY
        let height = home.app.windows.firstMatch.frame.height
        let start = home.app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7))
        let end = home.app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.7 - points / height))
        start.press(forDuration: 0.1, thenDragTo: end)
        let section = home.sectionShopping
        let moved = NSPredicate { _, _ in
            MainActor.assumeIsolated { section.frame.minY < before - 20 }
        }
        let result = XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: moved, object: nil)], timeout: 10
        )
        guard result == .completed else { return nil }
        return before - home.sectionShopping.frame.minY
    }

    @MainActor
    func testDSH12_scrollPositionIsKeptWhenTheDensityChanges() throws {
        let home = launchDashboard(fixture: "dashStress")
        XCTAssertTrue(home.viewSwitchCompact.exists, "dashboard.viewSwitchCompact is missing")
        let scrolled = try XCTUnwrap(scrollPage(home, by: 120), "the page did not scroll; the test would be vacuous")
        XCTAssertGreaterThan(scrolled, 20)
        XCTAssertTrue(home.viewSwitchCompact.isHittable, "the switch scrolled out of view; the test cannot switch")
        let anchor = home.sectionShopping.frame.minY

        for density in [DashboardHomeScreen.Density.compact, .rows, .detailed] {
            XCTAssertTrue(home.select(density), "\(density) did not become selected")
            XCTAssertEqual(
                home.sectionShopping.frame.minY, anchor, accuracy: 2,
                "the scroll position was not kept when switching to \(density)"
            )
        }
    }
}
