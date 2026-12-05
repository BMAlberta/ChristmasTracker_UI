//
//  DashboardDensityUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S5 (mock lane, red until S5): the three list densities of spec 01 section 5 (Detailed, Compact,
//  Rows) and the view switch that selects them. Fixture `dashStress` has every section: shopping
//  (child, member), done (done), own (self), following (viewer, coowner).
//
//  Contract used (spec 5, 5.2, 5.3, 5.4, 7; where the spec is silent the test says so):
//  - The switch is three icon-only buttons (`dashboard.viewSwitch*`), >= 44pt, each with a non-empty,
//    distinct VoiceOver label, in the SHOPPING FOR header, with the selected trait on the chosen one.
//  - Detailed and Compact entries are `dashboard.card.<id>`, Rows entries are `dashboard.row.<id>`
//    (the S3 contract of the DSH-12 test). Never both for one list.
//  - Each entry is ONE accessibility element in every density, and its label and value are the SAME
//    strings as in Detailed (spec 7: "NAME. TITLE."; own and following entries have no value and no
//    digits). The tag stays a sibling element `dashboard.tag.<id>` with the same words in every density
//    (spec 5.2 "tag or chevron", 5.3 "tag"), is never inside the entry and never in its label.
//  - Size: Compact is smaller than Detailed; a row is no taller than a Compact card and at least 64pt
//    (spec 7); consecutive rows of one section sit in one card, so they touch (gap of 2pt or less).
//  What is NOT asserted (not visible to XCUITest): avatar size, the tag icon replacing the initial in
//  Rows, the card edge, the segmented bar. Those are for the screenshot pack and the reviewer.
//  ui-test-speed-b S1: the ten tests are split over three classes (DashboardDensityUITests, DashboardDensityEntriesUITests,
//  DashboardDensitySizesUITests), shared base DashboardDensityCase.
//

import XCTest

final class DashboardDensityUITests: DashboardDensityCase {

    @MainActor
    func testDSH12_switch_threeIconButtonsWith44ptTargetsDistinctLabelsInTheShoppingHeader() throws {
        let home = launchDashboard(fixture: "dashStress")
        var labels: Set<String> = []
        for density in DashboardHomeScreen.Density.allCases {
            let control = home.viewSwitch(density)
            XCTAssertTrue(control.waitForExistence(timeout: 10), "dashboard.viewSwitch\(density.rawValue.capitalized) is missing")
            XCTAssertGreaterThanOrEqual(control.frame.width, 44, "\(density) switch is narrower than 44pt")
            XCTAssertGreaterThanOrEqual(control.frame.height, 44, "\(density) switch is shorter than 44pt")
            XCTAssertFalse(control.label.isEmpty, "\(density) switch has no VoiceOver label")
            XCTAssertFalse(control.label.contains("dashboard"), "the label is the identifier: \(control.label)")
            labels.insert(control.label)
            // In the SHOPPING FOR header: on the same line as the section label (spec 5), not elsewhere.
            XCTAssertLessThan(abs(control.frame.midY - home.sectionShopping.frame.midY), 30, "\(density) switch is not in the SHOPPING FOR header")
        }
        XCTAssertEqual(labels.count, 3, "the three switches need distinct labels: \(labels)")
        XCTAssertEqual(home.selectedDensity, .detailed, "exactly one switch, Detailed, is selected by default")
    }

    @MainActor
    func testDSH12_switch_exactlyOneSelectedAtATime() throws {
        let home = launchDashboard(fixture: "dashStress")
        for density in [DashboardHomeScreen.Density.compact, .rows, .detailed] {
            XCTAssertTrue(home.select(density), "\(density) did not become selected")
            XCTAssertEqual(home.selectedDensity, density, "not exactly one switch selected after choosing \(density)")
        }
    }

    @MainActor
    func testDSH12_persistence_compactSurvivesARelaunchAndSelectingDetailedAgainIsRemembered() throws {
        let home = launchDashboard(fixture: "standard")
        let detailedHeight = home.card(id: "mock-list-child").frame.height
        XCTAssertTrue(home.select(.compact), "the view switch of .compact is missing or did not become selected")
        home.app.terminate()

        let compact = signInAndWait(app: UITestLaunch.relaunchKeepingState(fixture: "standard", now: Self.pinnedNow))
        XCTAssertTrue(compact.viewSwitchCompact.waitForExistence(timeout: 10))
        XCTAssertEqual(compact.selectedDensity, .compact, "Compact was not remembered after a relaunch")
        XCTAssertTrue(compact.card(id: "mock-list-child").waitForExistence(timeout: 10))
        XCTAssertLessThan(compact.card(id: "mock-list-child").frame.height, detailedHeight, "the relaunch shows Detailed cards")
        XCTAssertTrue(compact.select(.detailed), "the view switch of .detailed is missing or did not become selected")
        compact.app.terminate()

        let detailed = signInAndWait(app: UITestLaunch.relaunchKeepingState(fixture: "standard", now: Self.pinnedNow))
        XCTAssertTrue(detailed.viewSwitchDetailed.waitForExistence(timeout: 10))
        XCTAssertEqual(detailed.selectedDensity, .detailed, "choosing Detailed again was not remembered")
        XCTAssertEqual(detailed.card(id: "mock-list-child").frame.height, detailedHeight, accuracy: 1)
    }
}
