//
//  DashboardStatCellLayoutUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S5 (mock lane): the SPENT stat cell must not wrap its value ("$1,160.00" broke into "$1,160.0" and
//  "0" at the default text size on fixture `dashOver`, S4 report, deviations).
//
//  Why a frame check and not a unit or source scan: the cell is ONE accessibility element and the text
//  inside it is not an element, so XCUITest cannot read the value's line count. A unit test on a line
//  limit or a minimum scale factor would pin one possible fix (lineLimit(1), minimumScaleFactor, a
//  smaller amount style) and pass for another that still wraps; a source scan would pin the code, not the
//  result. The rendered layout is the one stable observable: the cells are top aligned and size to their
//  content (`fixedSize(horizontal: false, vertical: true)`), so a cell whose value wraps is taller than a
//  cell whose value does not. BOUGHT ("5", "gifts") and SPENT ("$1,160.00", "this year") have the same
//  other lines (one label line, one sub line), so their heights are equal exactly when the SPENT value is
//  on one line. This holds for any fix (scaled, abbreviated or reflowed), as long as the value is one line.
//
//  Limit: it does not prove the value is not clipped; the audit (`.textClipped`) in
//  DashboardAccessibilityUITests covers that.
//

import XCTest

final class DashboardStatCellLayoutUITests: DashboardUITestCase {

    @MainActor
    private func requireCells(_ home: DashboardHomeScreen) {
        XCTAssertTrue(home.statBought.exists && home.statSpent.exists && home.statBudget.exists, "a stat cell is missing")
    }

    @MainActor
    func testDSH4_statCells_spentValueIsOnOneLineAtDefaultTextSize() throws {
        let home = launchDashboard(fixture: "dashOver")
        requireCells(home)
        XCTAssertTrue(home.statSpent.label.contains("$1,160.00"), "SPENT label: \(home.statSpent.label)")
        XCTAssertEqual(
            home.statSpent.frame.height, home.statBought.frame.height, accuracy: 1,
            "the SPENT cell is taller than the BOUGHT cell: its value wraps (\(home.statSpent.frame.height)pt vs \(home.statBought.frame.height)pt)"
        )
    }

    /// DSH1b-S2: the money pair of the BUDGET cell ("over $1,000.00") is not split at the default size. The cell
    /// has the same other lines as BOUGHT (label, value, one sub line; the alert icon sits on the sub line), so it
    /// is as tall as BOUGHT exactly when the pair is on one line. Before the fix the sub line broke after "over"
    /// (seen in the S1 dashOver screenshot: the cell was about 57pt taller). The pair strings themselves are
    /// pinned by `DashboardNonBreakingTests`; the meta line of Compact and Rows is hidden from the accessibility
    /// tree, so no frame query can see it and unit coverage is what pins it.
    @MainActor
    func testDSH4_statCells_budgetPairIsNotSplitAtDefaultTextSize() throws {
        let home = launchDashboard(fixture: "dashOver")
        requireCells(home)
        XCTAssertTrue(home.statBudget.label.contains("over $1,000.00"), "BUDGET label: \(home.statBudget.label)")
        XCTAssertEqual(
            home.statBudget.frame.height, home.statBought.frame.height, accuracy: 1,
            "the BUDGET cell is taller than the BOUGHT cell: its 'over $1,000.00' breaks (\(home.statBudget.frame.height)pt vs \(home.statBought.frame.height)pt)"
        )
    }

    @MainActor
    func testDSH4_statCells_cellsFitTheScreenAndDoNotOverlapAtDefaultTextSize() throws {
        let home = launchDashboard(fixture: "dashOver")
        requireCells(home)
        let screen = home.screenFrame
        for cell in [home.statBought, home.statSpent, home.statBudget] {
            XCTAssertGreaterThanOrEqual(cell.frame.minX, screen.minX - 1)
            XCTAssertLessThanOrEqual(cell.frame.maxX, screen.maxX + 1)
        }
        XCTAssertTrue(DashboardHomeScreen.areDisjoint([home.statBought, home.statSpent, home.statBudget]))
    }

    @MainActor
    func testDSH14_statCells_spentValueStaysOnOneLineAtAccessibility5() throws {
        // Cells reflow at large text (spec 3.4), so the BOUGHT and SPENT cells may sit in a row or alone.
        // Either way the SPENT value must stay on one line: same height as the BOUGHT cell (see the header).
        // The test-writer reads "does not clip or wrap into a broken form" as "the value stays one line".
        // If the design lets the value wrap at this size, the owner must say how a broken form is judged.
        let home = launchDashboard(fixture: "dashOver", dynamicType: "accessibility5")
        requireCells(home)
        XCTAssertTrue(home.statSpent.label.contains("$1,160.00"), "SPENT label: \(home.statSpent.label)")
        XCTAssertEqual(
            home.statSpent.frame.height, home.statBought.frame.height, accuracy: 1,
            "at accessibility5 the SPENT cell is taller than the BOUGHT cell: its value wraps (\(home.statSpent.frame.height)pt vs \(home.statBought.frame.height)pt)"
        )
        let screen = home.screenFrame
        for cell in [home.statBought, home.statSpent, home.statBudget] {
            XCTAssertGreaterThanOrEqual(cell.frame.minX, screen.minX - 1, "a cell starts left of the screen")
            XCTAssertLessThanOrEqual(cell.frame.maxX, screen.maxX + 1, "a cell runs past the right edge of the screen")
        }
        XCTAssertTrue(DashboardHomeScreen.areDisjoint([home.statBought, home.statSpent, home.statBudget]), "stat cells overlap")
    }
}
