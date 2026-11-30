//
//  DashboardPillLayoutUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S5 fix round (implementer, solo): at accessibility5 the countdown pill broke inside a word
//  ("40 days / to / Christm / as"), became tall, and pushed the plus button and the greeting down.
//  Rule: the pill may wrap only at spaces, and must not make the header taller than needed.
//
//  What the test can prove, from frames only (the pill is one accessibility element and its text cannot
//  be queried, so a line count or a mid-word break cannot be read):
//  - the pill is inside the screen width (no overflow, no clipping at the edges);
//  - the plus button is hittable and in the top part of the screen without scrolling (the pill did not
//    push it down);
//  - the pill is no taller than a bound, chosen from measurements (not guessed): before the fix the pill
//    measured 209pt (four lines, broken inside "Christmas"); after it, on its own full-width row, it
//    measures about 105pt, which is two lines broken at spaces (the phrase is wider than the screen at this
//    size, so one line is not possible without shortening the copy). The bound is 130pt: above the two-line
//    result, well under the broken one. A mid-word break adds lines, so it shows up as extra height.
//  What it cannot prove: the exact break points, or that no word is split inside a pill that is still under
//  the bound (the screenshot pack and the reviewer cover that).
//

import XCTest

final class DashboardPillLayoutUITests: DashboardUITestCase {

    private static let maxPillHeight: CGFloat = 130

    @MainActor
    private func assertPillLayout(fixture: String) {
        let home = launchDashboard(fixture: fixture, dynamicType: "accessibility5")
        XCTAssertTrue(home.pill.exists, "\(fixture): the countdown pill is missing")
        let screen = home.screenFrame
        let pill = home.pill.frame
        XCTAssertGreaterThanOrEqual(pill.minX, screen.minX - 1, "\(fixture): the pill starts left of the screen")
        XCTAssertLessThanOrEqual(pill.maxX, screen.maxX + 1, "\(fixture): the pill runs past the right edge")
        XCTAssertLessThanOrEqual(pill.height, Self.maxPillHeight, "\(fixture): the pill is \(pill.height)pt tall; it wraps inside words")
        XCTAssertTrue(home.newButton.isHittable, "\(fixture): the plus button is not tappable without scrolling")
        XCTAssertLessThan(home.newButton.frame.maxY, screen.height / 3, "\(fixture): the plus button was pushed down to \(home.newButton.frame.maxY)")
        XCTAssertGreaterThanOrEqual(home.newButton.frame.maxX, screen.maxX - 40, "\(fixture): the plus button left the trailing edge")
    }

    @MainActor
    func testDSH14_pill_accessibility5DashNearStaysInsideTheScreenAndKeepsThePlusButtonUp() throws {
        assertPillLayout(fixture: "dashNear")
    }

    @MainActor
    func testDSH14_pill_accessibility5DashOverStaysInsideTheScreenAndKeepsThePlusButtonUp() throws {
        assertPillLayout(fixture: "dashOver")
    }
}
