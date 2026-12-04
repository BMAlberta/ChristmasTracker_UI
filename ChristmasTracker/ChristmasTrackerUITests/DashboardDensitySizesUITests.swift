//
//  DashboardDensitySizesUITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: part of the density tests split out of DashboardDensityUITests (see that file for the contract).
//  Base class: DashboardDensityCase.
//

import XCTest

final class DashboardDensitySizesUITests: DashboardDensityCase {

    @MainActor
    func testDSH12_densities_limitTagsOfShoppingEntriesAreKeptInEveryDensity() throws {
        // dashOver: Jordan (member) is over the limit, Tommy (child) is near it. Spec 5.4 states the tag for
        // "the person" without naming a density, and 5.2/5.3 list the tag in Compact and Rows.
        let home = launchDashboard(fixture: "dashOver")
        for density in DashboardHomeScreen.Density.allCases {
            XCTAssertTrue(home.select(density), "the view switch of \(density) is missing or did not become selected")
            XCTAssertTrue(home.tag(id: "mock-list-member").waitForExistence(timeout: 10), "\(density): the Over by tag is missing")
            XCTAssertTrue(home.tag(id: "mock-list-member").label.hasPrefix("Over by"), "\(density): \(home.tag(id: "mock-list-member").label)")
            XCTAssertEqual(home.tag(id: "mock-list-child").label, "Near limit", "\(density)")
        }
    }

    @MainActor
    func testDSH12_densities_compactIsSmallerThanDetailedAndARowIsNoTallerThanACompactCard() throws {
        let home = launchDashboard(fixture: "dashStress")
        var detailed: [String: CGFloat] = [:]
        for id in everyID {
            XCTAssertTrue(home.reveal(home.card(id: id)))
            detailed[id] = home.card(id: id).frame.height
        }
        XCTAssertTrue(home.select(.compact), "the view switch of .compact is missing or did not become selected")
        var compact: [String: CGFloat] = [:]
        for id in everyID {
            XCTAssertTrue(home.reveal(home.card(id: id)))
            compact[id] = home.card(id: id).frame.height
            XCTAssertGreaterThanOrEqual(compact[id] ?? 0, 44, "a compact card of \(id) is under 44pt")
        }
        // The entries with numbers (shopping) drop their figure cells in Compact: strictly smaller.
        for id in shopping {
            XCTAssertLessThan(compact[id] ?? .infinity, detailed[id] ?? 0, "Compact card of \(id) is not smaller than Detailed")
        }
        for id in everyID {
            XCTAssertLessThanOrEqual(compact[id] ?? .infinity, detailed[id] ?? 0, "Compact card of \(id) is taller than Detailed")
        }
        XCTAssertTrue(home.select(.rows), "the view switch of .rows is missing or did not become selected")
        for id in everyID {
            let row = home.row(id: id)
            XCTAssertTrue(home.reveal(row))
            XCTAssertGreaterThanOrEqual(row.frame.height, 64, "the row of \(id) is under 64pt (spec 7)")
            XCTAssertLessThanOrEqual(row.frame.height, (compact[id] ?? 0) + 1, "the row of \(id) is taller than its Compact card")
        }
    }

    @MainActor
    func testDSH12_rows_consecutiveRowsOfOneSectionShareOneCard() throws {
        // Spec 5.3: "Grouped rows in one card per section". Rows of one section touch (1pt separators),
        // while Compact cards are separate cards with a gap between them.
        let home = launchDashboard(fixture: "dashStress")
        XCTAssertTrue(home.select(.rows), "the view switch of .rows is missing or did not become selected")
        for pair in [shopping, following] {
            let first = home.row(id: pair[0])
            let second = home.row(id: pair[1])
            XCTAssertTrue(home.reveal(second))
            XCTAssertTrue(first.exists && second.exists)
            let gap = second.frame.minY - first.frame.maxY
            XCTAssertLessThanOrEqual(gap, 2, "rows \(pair) are separate cards (gap \(gap)pt), not one grouped card")
            XCTAssertGreaterThanOrEqual(gap, -1, "rows \(pair) overlap")
        }
        // Different sections are different cards: the section label sits between them.
        XCTAssertTrue(DashboardHomeScreen.areOrderedTopDown([home.row(id: "mock-list-member"), home.sectionDone, home.row(id: "mock-list-done"), home.sectionOwn, home.row(id: "mock-list-self")]))
    }
}
