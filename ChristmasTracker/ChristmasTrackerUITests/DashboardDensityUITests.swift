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
//

import XCTest

final class DashboardDensityUITests: DashboardUITestCase {

    private let shopping = ["mock-list-child", "mock-list-member"]
    private let done = ["mock-list-done"]
    private let own = ["mock-list-self"]
    private let following = ["mock-list-viewer", "mock-list-coowner"]
    private var everyID: [String] { shopping + done + own + following }
    private var numberFreeIDs: [String] { own + following }

    private struct Snapshot {
        let label: String
        let value: String
        let tagLabel: String?
    }

    // MARK: Switch control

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

    // MARK: Entries in every density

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

    // MARK: Sizes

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

    // MARK: Persistence of each density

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

    // MARK: Archived link in every density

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
