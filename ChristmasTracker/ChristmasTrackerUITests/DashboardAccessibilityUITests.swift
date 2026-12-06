//
//  DashboardAccessibilityUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3, reviewed in DSH1-S5 (mock lane): DSH-14 large text. The `dashStress` fixture (every section
//  filled, alert and warn states) at the largest Dynamic Type size (`-uiTestDynamicType accessibility5`),
//  in light and dark.
//
//  Review of the S3 version: it failed with "Dynamic Type font sizes are unsupported" on every run and so
//  asserted nothing about the screen. Cause: `.dynamicType` is an audit of the SYSTEM text size setting
//  (it needs the app to react to the system content size category). The app's `-uiTestDynamicType` flag
//  sets the size INSIDE the app with `.dynamicTypeSize(...)`, which the audit does not see, so the audit
//  reports the fonts as unsupported at any size. The mechanism of the app is right (it is the only one the
//  scripts can use: `simctl ui content_size` is not allowed here); the audit set was wrong. So:
//   - the system audit now runs with `.textClipped, .hitRegion, .sufficientElementDescription, .trait`;
//   - the real large text checks are explicit assertions on the rendered layout, below.
//  The audit fails the test on ANY issue (no handler). If it reports a false positive that cannot be
//  judged, the implementer narrows it with a documented issue handler for that one issue, never an
//  audit-wide opt out.
//
//  Asserted at accessibility5: the header controls are on screen and hittable (plus button, switches after
//  scrolling, 44pt), no stat cell, and no entry, runs past the screen edges or overlaps a neighbour, the
//  stat cells do not overlap each other, the sentence does not overlap the cells, and the SPENT value is
//  on one line (DashboardStatCellLayoutUITests has the default-size case and the reasoning).
//

import XCTest

final class DashboardAccessibilityUITests: DashboardUITestCase {

    private static let auditTypes: XCUIAccessibilityAuditType = [
        .textClipped, .hitRegion, .sufficientElementDescription, .trait
    ]

    @MainActor
    private func launchLargest(appearance: String) -> DashboardHomeScreen {
        launchDashboard(fixture: "dashStress", dynamicType: "accessibility5", appearance: appearance)
    }

    @MainActor
    private func auditLargestText(appearance: String) throws {
        let home = launchLargest(appearance: appearance)
        XCTAssertTrue(home.header.exists, "dashboard.header is missing at the largest text size")
        for element in [home.statBought, home.statSpent, home.statBudget, home.sectionShopping] {
            XCTAssertTrue(element.exists, "an element is missing at the largest text size")
        }
        try home.app.performAccessibilityAudit(for: Self.auditTypes)
    }

    @MainActor
    private func assertLayoutAtLargestText(appearance: String) throws {
        let home = launchLargest(appearance: appearance)
        let screen = home.screenFrame

        // Header: nothing runs past the edges or overlaps.
        let cells = [home.statBought, home.statSpent, home.statBudget]
        for cell in cells {
            XCTAssertGreaterThanOrEqual(cell.frame.minX, screen.minX - 1, "a stat cell starts left of the screen")
            XCTAssertLessThanOrEqual(cell.frame.maxX, screen.maxX + 1, "a stat cell runs past the right edge")
        }
        XCTAssertTrue(DashboardHomeScreen.areDisjoint(cells), "stat cells overlap each other")
        XCTAssertLessThanOrEqual(home.sentence.frame.maxY, (cells.map(\.frame.minY).min() ?? 0) + 1, "the sentence overlaps the stat cells")
        XCTAssertEqual(home.statSpent.frame.height, home.statBought.frame.height, accuracy: 1, "the SPENT value wraps")

        // Controls are reachable.
        XCTAssertTrue(home.newButton.isHittable, "the plus button is not reachable at the largest text size")
        XCTAssertGreaterThanOrEqual(home.newButton.frame.width, 44)
        XCTAssertGreaterThanOrEqual(home.newButton.frame.height, 44)
        for density in DashboardHomeScreen.Density.allCases {
            let control = home.viewSwitch(density)
            XCTAssertTrue(control.exists, "\(density) switch is missing at the largest text size")
            XCTAssertTrue(home.scrollUntilHittable(control), "\(density) switch is not reachable at the largest text size")
            XCTAssertGreaterThanOrEqual(control.frame.width, 44)
            XCTAssertGreaterThanOrEqual(control.frame.height, 44)
            XCTAssertGreaterThanOrEqual(control.frame.minX, screen.minX - 1)
            XCTAssertLessThanOrEqual(control.frame.maxX, screen.maxX + 1)
        }

        // Entries (Detailed, Compact, Rows): inside the screen width, in order, never overlapping.
        let ids = ["mock-list-child", "mock-list-member", "mock-list-done", "mock-list-self", "mock-list-viewer", "mock-list-coowner"]
        for density in DashboardHomeScreen.Density.allCases {
            XCTAssertTrue(home.select(density), "\(density) did not become selected")
            var entries: [XCUIElement] = []
            for id in ids {
                let entry = home.entry(id: id, in: density)
                XCTAssertTrue(home.reveal(entry), "\(density): the entry \(id) is missing at the largest text size")
                XCTAssertGreaterThanOrEqual(entry.frame.minX, screen.minX - 1, "\(density): \(id) starts left of the screen")
                XCTAssertLessThanOrEqual(entry.frame.maxX, screen.maxX + 1, "\(density): \(id) runs past the right edge")
                XCTAssertGreaterThanOrEqual(entry.frame.height, 44, "\(density): \(id) is under 44pt")
                entries.append(entry)
            }
            XCTAssertTrue(DashboardHomeScreen.areDisjoint(entries), "\(density): entries overlap at the largest text size")
            XCTAssertTrue(DashboardHomeScreen.areOrderedTopDown(entries), "\(density): entries are out of order")
        }
    }

    @MainActor
    func testDSH14_largeText_accessibility5LightPassesTheAudit() throws {
        try auditLargestText(appearance: "light")
    }

    @MainActor
    func testDSH14_largeText_accessibility5DarkPassesTheAudit() throws {
        try auditLargestText(appearance: "dark")
    }

    @MainActor
    func testDSH14_largeText_accessibility5LightLayoutHoldsInEveryDensity() throws {
        try assertLayoutAtLargestText(appearance: "light")
    }

    @MainActor
    func testDSH14_largeText_accessibility5DarkLayoutHoldsInEveryDensity() throws {
        try assertLayoutAtLargestText(appearance: "dark")
    }

    // MARK: POLISH3-1 (R7): the tag chip of the Detailed card is below the name and title at accessibility sizes
    //
    // What the harness can see: the card is ONE accessibility element (`dashboard.card.<id>`) and its drawn name and
    // title are hidden from accessibility, so the name and title frames are NOT queryable. The assertions are the
    // closest ones:
    //  - the chip (`dashboard.tag.<id>`) top is at least one chip height below the card top. In the trailing layout the
    //    chip top is only the card padding from the card top; stacked under a name and a title (each at least a line
    //    of accessibility text) it is padding + two lines, which is more than one chip height;
    //  - the chip is not beside the text: it starts in the left half of the card and fits inside the card;
    //  - the card spans at least half the screen, so the full width the name gets is the card's (the name width itself
    //    cannot be read).

    private static let nearListId = "mock-list-child"

    @MainActor
    private func assertChipIsStacked(fixture: String, listId: String, expectedWords: String, appearance: String) {
        let home = launchDashboard(
            fixture: fixture, dynamicType: "accessibility5", appearance: appearance, dashboardDensity: "detailed"
        )
        let card = home.card(id: listId)
        let tag = home.tag(id: listId)
        XCTAssertTrue(home.reveal(card), "\(fixture): the card is missing")
        XCTAssertTrue(home.reveal(tag), "\(fixture): the chip is missing")
        XCTAssertTrue(tag.label.contains(expectedWords), "\(fixture): the chip words are '\(tag.label)', not '\(expectedWords)'")

        let cardFrame = card.frame
        let tagFrame = tag.frame
        XCTAssertGreaterThanOrEqual(
            tagFrame.minY - cardFrame.minY, tagFrame.height,
            "\(fixture): the chip is at the top of the card (beside the name), not below the name and title"
        )
        XCTAssertLessThan(
            tagFrame.minX, cardFrame.midX, "\(fixture): the chip sits in the right half of the card (the trailing layout)"
        )
        XCTAssertLessThanOrEqual(tagFrame.maxX, cardFrame.maxX + 1, "\(fixture): the chip runs past the card")
        XCTAssertGreaterThanOrEqual(tagFrame.minX, cardFrame.minX - 1, "\(fixture): the chip starts left of the card")
        XCTAssertGreaterThanOrEqual(
            cardFrame.width, home.screenFrame.width / 2, "\(fixture): the card is narrower than half the screen"
        )
    }

    @MainActor
    func testPOLISH3_1_nearLimitChipIsBelowTheNameAtAccessibility5Light() throws {
        assertChipIsStacked(fixture: "dashNear", listId: Self.nearListId, expectedWords: "Near limit", appearance: "light")
    }

    @MainActor
    func testPOLISH3_1_nearLimitChipIsBelowTheNameAtAccessibility5Dark() throws {
        assertChipIsStacked(fixture: "dashNear", listId: Self.nearListId, expectedWords: "Near limit", appearance: "dark")
    }

    @MainActor
    func testPOLISH3_1_overChipIsBelowTheNameAtAccessibility5() throws {
        assertChipIsStacked(fixture: "dashOver", listId: "mock-list-member", expectedWords: "Over by", appearance: "light")
    }

    @MainActor
    func testPOLISH3_1_normalSizeChipStaysTopRight() throws {
        let home = launchDashboard(fixture: "dashNear", appearance: "light", dashboardDensity: "detailed")
        let card = home.card(id: Self.nearListId)
        let tag = home.tag(id: Self.nearListId)
        XCTAssertTrue(card.waitForExistence(timeout: 10), "the card is missing")
        XCTAssertTrue(tag.waitForExistence(timeout: 10), "the chip is missing")
        XCTAssertGreaterThanOrEqual(tag.frame.minX, card.frame.midX, "the chip is not in the right half at the normal size")
        XCTAssertLessThan(tag.frame.minY - card.frame.minY, tag.frame.height * 2, "the chip is not at the top at the normal size")
    }
}
