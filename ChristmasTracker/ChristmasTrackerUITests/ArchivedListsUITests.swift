//
//  ArchivedListsUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S5 (mock lane, red until S5): the archived lists screen in Rows style (spec 01 5.3 and section 9
//  question 5, "confirm it reuses the Rows style"; S4 ruling 7 left it minimal).
//
//  Contract used:
//  - `dashboard.archived` opens `archived.root`; each archived list is ONE element `archived.row.<id>`,
//    label "NAME. TITLE." (as on the dashboard), at least 64pt high (spec 7), no accessibility value.
//  - Rows style: the rows are grouped in ONE card (spec 5.3), so consecutive rows touch (gap of 2pt or
//    less), unlike separate cards which have a gap of AppSpacing.sm (8pt).
//  - Privacy and the year rule: an archived list shows no counts, tag, edge or spend (S4 comment, spec 5.4
//    year rule). So no `dashboard.tag.*` exists on this screen and no label or value carries a digit.
//  - The empty archived state is NOT tested: no flow reaches it (the link exists only when an archived
//    list exists) and the spec has no copy for it. See the S5 report, ambiguities.
//

import XCTest

final class ArchivedListsUITests: DashboardUITestCase {

    private let first = "mock-list-archived"
    private let second = "mock-list-archived-2"

    @MainActor
    private func openArchived(fixture: String = "dashArchivedOnly") -> ArchivedListsScreen {
        let home = launchDashboard(fixture: fixture)
        XCTAssertTrue(home.reveal(home.archived), "dashboard.archived is missing")
        home.archived.tap()
        let screen = ArchivedListsScreen(app: home.app)
        XCTAssertTrue(screen.waitUntilVisible(), "the archived lists screen did not open")
        return screen
    }

    @MainActor
    func testArchived_rowsAreOneElementEachWithNameAndTitleAndNoValue() throws {
        let screen = openArchived()
        for id in [first, second] {
            let row = screen.row(id: id)
            XCTAssertTrue(row.waitForExistence(timeout: 10), "archived.row.\(id) is missing")
            XCTAssertNotNil(row.label.range(of: #"^.+\. .+\.$"#, options: .regularExpression), "label is not 'NAME. TITLE.': \(row.label)")
            XCTAssertEqual(DashboardHomeScreen.value(of: row), "", "an archived row has a value")
            XCTAssertFalse(DashboardHomeScreen.hasDigitOrCurrency(row.label), "an archived row shows a number: \(row.label)")
            XCTAssertGreaterThanOrEqual(row.frame.height, 64, "an archived row is under 64pt (spec 7)")
            XCTAssertEqual(DashboardHomeScreen.barLikeDescendants(of: row).count, 0)
        }
        XCTAssertEqual(screen.rows.count, 2, "the screen shows other rows than the archived lists")
        XCTAssertTrue(screen.row(id: first).label.contains("Archived Sample List"))
        XCTAssertTrue(screen.row(id: second).label.contains("Older Archived List"))
    }

    @MainActor
    func testArchived_showsNoTagEdgeCountsOrSpend() throws {
        let screen = openArchived()
        XCTAssertTrue(screen.row(id: first).waitForExistence(timeout: 10))
        let tags = screen.app.descendants(matching: .any).matching(
            NSPredicate(format: "identifier BEGINSWITH %@", UITestIdentifiers.Dashboard.tagPrefix + ".")
        )
        XCTAssertEqual(tags.count, 0, "an archived list shows a tag")
        for index in 0..<screen.rows.count {
            XCTAssertEqual(DashboardHomeScreen.value(of: screen.rows.element(boundBy: index)), "", "an archived row carries a value")
        }
    }

    @MainActor
    func testArchived_rowsAreGroupedInOneCardLikeTheRowsDensity() throws {
        let screen = openArchived()
        let upper = screen.row(id: first)
        let lower = screen.row(id: second)
        XCTAssertTrue(upper.waitForExistence(timeout: 10) && lower.exists)
        let ordered = upper.frame.minY < lower.frame.minY ? (upper, lower) : (lower, upper)
        let gap = ordered.1.frame.minY - ordered.0.frame.maxY
        XCTAssertLessThanOrEqual(gap, 2, "the archived rows are separate cards (gap \(gap)pt), not grouped rows")
        XCTAssertGreaterThanOrEqual(gap, -1, "the archived rows overlap")
    }

    @MainActor
    func testArchived_sameRowsAreUsedWhenTheDashboardIsInRowsDensity() throws {
        // The archived screen is Rows style whatever the dashboard setting is; it does not follow it.
        let home = launchDashboard(fixture: "dashStress")
        XCTAssertTrue(home.select(.compact), "the view switch of .compact is missing or did not become selected")
        XCTAssertTrue(home.reveal(home.archived))
        home.archived.tap()
        let screen = ArchivedListsScreen(app: home.app)
        XCTAssertTrue(screen.waitUntilVisible())
        XCTAssertTrue(screen.row(id: first).waitForExistence(timeout: 10), "archived.row.\(first) is missing")
        XCTAssertFalse(home.card(id: first).exists, "an archived list is a dashboard card")
        XCTAssertGreaterThanOrEqual(screen.row(id: first).frame.height, 64)
    }

    @MainActor
    func testArchived_tappingARowOpensListDetail() throws {
        let screen = openArchived()
        let row = screen.row(id: first)
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        row.tap()
        XCTAssertTrue(ListDetailScreen(app: screen.app).waitUntilVisible(), "List detail did not open")
    }
}
