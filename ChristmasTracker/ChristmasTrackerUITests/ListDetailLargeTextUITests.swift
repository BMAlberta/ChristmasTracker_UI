//
//  ListDetailLargeTextUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9 (mock lane, runs in Full; run it per class with `--only ListDetailLargeTextUITests`): LST-23, the REAL
//  list screen of `mock-list-child` (standard fixture) at the largest Dynamic Type size
//  (`-uiTestDynamicType accessibility5`), in light and in dark. Same mechanism and audit set as
//  `DashboardAccessibilityUITests` (see the long note there: the system audit cannot see the in-app size, so the
//  real large-text checks are explicit assertions on the rendered layout; the audit runs with
//  `.textClipped, .hitRegion, .sufficientElementDescription, .trait` and fails the test on ANY issue).
//
//  Asserted: the header buttons (back, menu, plus) are hittable and at least 44pt; the three stat cells are inside
//  the screen width and do not overlap each other or the sentence; the three item view switches and a Buy button
//  are reachable by scrolling, at least 44pt and inside the screen width; the menu opens and its rows are reachable.
//  Not asserted: the gallery's one-column rule (a pure unit rule, `GalleryLayout`).
//

import XCTest

final class ListDetailLargeTextUITests: ListDetailUITestCase {

    private static let auditTypes: XCUIAccessibilityAuditType = [
        .textClipped, .hitRegion, .sufficientElementDescription, .trait
    ]

    private let openItem = "mock-item-child-3"

    @MainActor
    private func openLargest(appearance: String) -> ListDetailScreen {
        let (_, detail) = openList("mock-list-child", dynamicType: "accessibility5", appearance: appearance)
        XCTAssertTrue(detail.row(id: openItem).waitForExistence(timeout: 20), "the item rows did not appear")
        return detail
    }

    /// At least 44pt each way and inside the screen's width. Large text is set the SYSTEM way
    /// (`-UIPreferredContentSizeCategoryName`), which reaches presented sheets; the `-uiTestDynamicType` root override
    /// did not (see `ListDetailUITestCase.launchWithSystemSize`).
    private func assertTarget(_ element: XCUIElement, _ name: String, in screen: CGRect) {
        XCTAssertGreaterThanOrEqual(element.frame.width, 44, "\(name) is narrower than 44pt")
        XCTAssertGreaterThanOrEqual(element.frame.height, 44, "\(name) is shorter than 44pt")
        XCTAssertGreaterThanOrEqual(element.frame.minX, screen.minX - 1, "\(name) starts left of the screen")
        XCTAssertLessThanOrEqual(element.frame.maxX, screen.maxX + 1, "\(name) runs past the right edge")
    }

    /// POLISH1-4 (B4): the round buttons scale with the text but stop at 56pt (`AppSize.roundButtonMax`).
    private func assertRoundCap(_ element: XCUIElement, _ name: String) {
        XCTAssertLessThanOrEqual(element.frame.width, 56 + 1, "\(name) is wider than the 56pt cap")
        XCTAssertLessThanOrEqual(element.frame.height, 56 + 1, "\(name) is taller than the 56pt cap")
    }

    @MainActor
    private func assertLayoutAtLargestText(appearance: String) throws {
        let detail = openLargest(appearance: appearance)
        let screen = detail.app.windows.firstMatch.frame

        // Header buttons.
        for (name, control) in [("back", detail.backButton), ("menu", detail.menuButton), ("plus", detail.addButton)] {
            XCTAssertTrue(control.exists, "\(name) is missing at the largest text size")
            XCTAssertTrue(control.isHittable, "\(name) is not reachable at the largest text size")
            assertTarget(control, name, in: screen)
            assertRoundCap(control, name)
        }

        // Cells reflow: inside the width, not overlapping, below the sentence.
        let cells = [detail.statBought, detail.statByYou, detail.statSpent]
        for cell in cells {
            XCTAssertTrue(cell.exists, "a stat cell is missing at the largest text size")
            XCTAssertGreaterThanOrEqual(cell.frame.minX, screen.minX - 1, "a stat cell starts left of the screen")
            XCTAssertLessThanOrEqual(cell.frame.maxX, screen.maxX + 1, "a stat cell runs past the right edge")
        }
        XCTAssertTrue(DashboardHomeScreen.areDisjoint(cells), "stat cells overlap each other")
        XCTAssertLessThanOrEqual(
            detail.sentence.frame.maxY, (cells.map(\.frame.minY).min() ?? 0) + 1, "the sentence overlaps the stat cells"
        )

        // The menu opens and its rows are reachable.
        detail.menuButton.tap()
        XCTAssertTrue(detail.app.staticTexts["List actions"].waitForExistence(timeout: 10), "the List actions sheet did not open")
        let rowIds = [UITestIdentifiers.ListBody.menuEdit, UITestIdentifiers.ListBody.menuMembers, UITestIdentifiers.ListBody.menuArchive]
        waitUntilStill(detail.app.buttons[rowIds[0]])
        // The text in the sheet IS large (a title at the default size is about 29pt tall).
        XCTAssertGreaterThan(detail.app.staticTexts["List actions"].frame.height, 45, "the sheet text is not at the large size")
        for row in rowIds {
            let button = detail.app.buttons[row]
            XCTAssertTrue(button.exists, "\(row) is missing at the largest text size")
            XCTAssertTrue(scrollUntilHittable(button, in: detail.app), "\(row) is not reachable at the largest text size")
            waitUntilStill(button)
            assertTarget(button, row, in: screen)
            XCTAssertGreaterThanOrEqual(button.frame.minY, screen.minY, "\(row) is clipped at the top")
            XCTAssertLessThanOrEqual(button.frame.maxY, screen.maxY, "\(row) is clipped at the bottom")
        }
    }

    @MainActor
    private func assertScrolledControlsAtLargestText(appearance: String) throws {
        let detail = openLargest(appearance: appearance)
        let screen = detail.app.windows.firstMatch.frame
        for (name, control) in [
            ("Detailed", detail.itemViewDetailed), ("Compact", detail.itemViewCompact), ("Gallery", detail.itemViewGallery)
        ] {
            XCTAssertTrue(control.exists, "\(name) switch is missing at the largest text size")
            XCTAssertTrue(scrollUntilHittable(control, in: detail.app), "\(name) switch is not reachable at the largest text size")
            assertTarget(control, "\(name) switch", in: screen)
        }
        let buy = detail.buy(id: openItem)
        XCTAssertTrue(buy.exists, "the Buy button is missing at the largest text size")
        XCTAssertTrue(scrollUntilHittable(buy, in: detail.app), "the Buy button is not reachable at the largest text size")
        assertTarget(buy, "the Buy button", in: screen)
        assertRoundCap(buy, "the Buy button")
    }

    @MainActor
    private func auditLargestText(appearance: String) throws {
        let detail = openLargest(appearance: appearance)
        XCTAssertTrue(detail.header.exists, "list.header is missing at the largest text size")
        try detail.app.performAccessibilityAudit(for: Self.auditTypes)
    }

    @MainActor
    func testLST23_largeText_accessibility5LightHeaderCellsAndMenuHold() throws {
        try assertLayoutAtLargestText(appearance: "light")
    }

    @MainActor
    func testLST23_largeText_accessibility5DarkHeaderCellsAndMenuHold() throws {
        try assertLayoutAtLargestText(appearance: "dark")
    }

    @MainActor
    func testLST23_largeText_accessibility5LightSwitchesAndBuyAreReachable() throws {
        try assertScrolledControlsAtLargestText(appearance: "light")
    }

    @MainActor
    func testLST23_largeText_accessibility5DarkSwitchesAndBuyAreReachable() throws {
        try assertScrolledControlsAtLargestText(appearance: "dark")
    }

    @MainActor
    func testLST23_largeText_accessibility5LightPassesTheAudit() throws {
        try auditLargestText(appearance: "light")
    }

    @MainActor
    func testLST23_largeText_accessibility5DarkPassesTheAudit() throws {
        try auditLargestText(appearance: "dark")
    }

    /// POLISH6-2 (F10): the group header's icon tile stops at 44pt at accessibility 5 (absolute, not a ratio).
    @MainActor
    func testPOLISH6_2_accessibility5_groupIconTileIsAtMost44pt() throws {
        let detail = openLargest(appearance: "light")
        let tile = detail.sheetElement(UITestIdentifiers.ListBody.groupOpen + UITestIdentifiers.ListBody.groupTileSuffix)
        var swipes = 0
        while !tile.exists, swipes < 6 {
            detail.app.swipeUp()
            swipes += 1
        }
        XCTAssertTrue(tile.exists, "the group icon tile is not in the accessibility tree")
        waitUntilStill(tile)
        XCTAssertLessThanOrEqual(tile.frame.height, 44 + 0.5, "the tile is \(tile.frame.height)pt tall")
        XCTAssertLessThanOrEqual(tile.frame.width, 44 + 0.5, "the tile is \(tile.frame.width)pt wide")
        XCTAssertGreaterThan(tile.frame.height, 0, "the tile has no height")
    }
}
