//
//  DashboardDensityEntriesUITests.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: part of the density tests split out of DashboardDensityUITests (see that file for the contract).
//  Base class: DashboardDensityCase.
//

import XCTest

final class DashboardDensityEntriesUITests: DashboardDensityCase {

    private struct Snapshot {
        let label: String
        let value: String
        let tagLabel: String?
    }

    @MainActor
    func testDSH12_densities_everyEntryIsOneElementWithTheSameLabelValueAndTagAsDetailed() throws {
        let home = launchDashboard(fixture: "dashStress")
        var baseline: [String: Snapshot] = [:]
        for id in everyID {
            let entry = home.card(id: id)
            XCTAssertTrue(home.reveal(entry), "Detailed: the entry \(id) is missing")
            baseline[id] = Snapshot(label: entry.label, value: DashboardHomeScreen.value(of: entry), tagLabel: home.tag(id: id).exists ? home.tag(id: id).label : nil)
        }
        // The comparison is not vacuous: a following entry has a tag, a shopping entry has a value.
        XCTAssertNotNil(baseline["mock-list-viewer"]?.tagLabel, "the viewer entry has no tag in Detailed")
        XCTAssertNotEqual(baseline["mock-list-child"]?.value, "", "the shopping entry has no value in Detailed")

        for density in [DashboardHomeScreen.Density.compact, .rows] {
            XCTAssertTrue(home.select(density), "\(density) did not become selected")
            for id in everyID {
                guard let expected = baseline[id] else { continue }
                let entry = home.entry(id: id, in: density)
                XCTAssertTrue(home.reveal(entry), "\(density): the entry \(id) is missing")
                if density == .rows {
                    XCTAssertFalse(home.card(id: id).exists, "Rows: a card identifier is still used for \(id)")
                } else {
                    XCTAssertFalse(home.row(id: id).exists, "Compact: a row identifier is used for \(id)")
                }
                XCTAssertEqual(entry.label, expected.label, "\(density): label of \(id) differs from Detailed")
                XCTAssertEqual(DashboardHomeScreen.value(of: entry), expected.value, "\(density): value of \(id) differs from Detailed")
                XCTAssertEqual(DashboardHomeScreen.barLikeDescendants(of: entry).count, 0, "\(density): \(id) exposes a bar-like element")
                XCTAssertEqual(entry.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "dashboard.")).count, 0, "\(density): \(id) has dashboard.* children; the entry must be one element")
                let tag = home.tag(id: id)
                if let expectedTag = expected.tagLabel {
                    XCTAssertTrue(tag.exists, "\(density): the tag of \(id) is missing")
                    XCTAssertEqual(tag.label, expectedTag, "\(density): tag words of \(id) differ from Detailed")
                    XCTAssertFalse(entry.label.contains(expectedTag), "\(density): the tag words are in the label of \(id)")
                    XCTAssertFalse(entry.descendants(matching: .any)[UITestIdentifiers.Dashboard.tag(id: id)].exists, "\(density): the tag of \(id) is inside the entry, not a sibling")
                } else {
                    XCTAssertFalse(tag.exists, "\(density): \(id) shows a tag that Detailed does not")
                }
            }
        }
    }

    @MainActor
    func testDSH12_densities_ownAndFollowingEntriesNeverCarryCountsInCompactOrRows() throws {
        let home = launchDashboard(fixture: "dashStress")
        for density in [DashboardHomeScreen.Density.compact, .rows] {
            XCTAssertTrue(home.select(density), "the view switch of \(density) is missing or did not become selected")
            for id in numberFreeIDs {
                let entry = home.entry(id: id, in: density)
                XCTAssertTrue(home.reveal(entry), "\(density): the entry \(id) is missing")
                XCTAssertEqual(DashboardHomeScreen.value(of: entry), "", "\(density): \(id) has an accessibility value")
                XCTAssertFalse(DashboardHomeScreen.hasDigitOrCurrency(entry.label), "\(density): \(id) label has digits or currency: \(entry.label)")
                let tag = home.tag(id: id)
                if tag.exists, id != "mock-list-self" {
                    XCTAssertFalse(DashboardHomeScreen.hasDigitOrCurrency(tag.label), "\(density): the tag of \(id) carries a number: \(tag.label)")
                }
            }
        }
    }

    @MainActor
    func testDSH12_densities_viewerAndCoOwnerKeepTheirTagWordsInEveryDensity() throws {
        let home = launchDashboard(fixture: "dashStress")
        for density in DashboardHomeScreen.Density.allCases {
            XCTAssertTrue(home.select(density), "the view switch of \(density) is missing or did not become selected")
            XCTAssertTrue(home.reveal(home.tag(id: "mock-list-viewer")), "\(density): the Viewer tag is missing")
            XCTAssertEqual(home.tag(id: "mock-list-viewer").label, "Viewer", "\(density)")
            XCTAssertTrue(home.reveal(home.tag(id: "mock-list-coowner")), "\(density): the Co-owner tag is missing")
            XCTAssertEqual(home.tag(id: "mock-list-coowner").label, "Co-owner", "\(density)")
        }
    }

    @MainActor
    func testDSH12_densities_archivedLinkKeepsItsCountInEveryDensity() throws {
        let home = launchDashboard(fixture: "dashStress")
        for density in DashboardHomeScreen.Density.allCases {
            XCTAssertTrue(home.select(density), "the view switch of \(density) is missing or did not become selected")
            XCTAssertTrue(home.reveal(home.archived), "\(density): the archived link is missing")
            XCTAssertTrue(home.archived.label.contains("(1)"), "\(density): \(home.archived.label)")
        }
    }
}
