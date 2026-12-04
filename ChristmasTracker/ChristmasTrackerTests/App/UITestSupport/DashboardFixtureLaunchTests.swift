//
//  DashboardFixtureLaunchTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S3 (red until the implementer adds the cases): every new dashboard fixture round-trips through
//  `-mockFixture <rawValue>`, unknown names are still rejected, and the case list is complete.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard fixture launch Tests")
struct DashboardFixtureLaunchTests {

    fileprivate static let cases: [(MockFixture, String)] = [
        (.dashFresh, "dashFresh"), (.dashNear, "dashNear"), (.dashOver, "dashOver"),
        (.dashOverTotal, "dashOverTotal"), (.dashAllBought, "dashAllBought"), (.dashSolo, "dashSolo"),
        (.dashSoloShared, "dashSoloShared"), (.dashViewerOnly, "dashViewerOnly"),
        (.dashArchivedOnly, "dashArchivedOnly"), (.dashOlderYear, "dashOlderYear"),
        (.dashDuplicates, "dashDuplicates"), (.dashStale, "dashStale"), (.dashSlowLoad, "dashSlowLoad"),
        (.dashStress, "dashStress")
    ]

    private func parse(_ arguments: [String]) -> UITestLaunchOptions {
        UITestLaunchOptions.parse(arguments: arguments, isProductionEnvironment: false)
    }

    @Test("raw values equal the case names", arguments: DashboardFixtureLaunchTests.cases)
    func rawValue(fixture: MockFixture, name: String) {
        #expect(fixture.rawValue == name)
        #expect(MockFixture(rawValue: name) == fixture)
    }

    @Test("-mockFixture <rawValue> selects the fixture and rejects nothing", arguments: DashboardFixtureLaunchTests.cases)
    func parsesFromArguments(fixture: MockFixture, name: String) {
        let options = parse(["-mockFixture", name])
        #expect(options.fixture == fixture)
        #expect(options.rejectedArguments.isEmpty)
        #expect(options.isValid)
    }

    @Test("an unknown dash fixture name is rejected and the standard fixture stays")
    func unknownStillRejected() {
        let options = parse(["-mockFixture", "dashBogus"])
        #expect(options.fixture == .standard)
        #expect(options.rejectedArguments == ["-mockFixture=dashBogus"])
    }

    @Test("the fixture list has 26 distinct cases: the four old ones, the fourteen dashboard ones, dashFullError, childrenFullError, listItemsError, listMembers, purchaseError, listScenarios, listOlderYear and listActionErrors")
    func caseCount() {
        #expect(MockFixture.allCases.count == 26)
        #expect(Set(MockFixture.allCases.map(\.rawValue)).count == 26)
        #expect(Set(MockFixture.allCases.map(\.rawValue)).contains("dashFullError"))
        #expect(Set(MockFixture.allCases.map(\.rawValue)).contains("childrenFullError"))
        for (fixture, _) in Self.cases { #expect(MockFixture.allCases.contains(fixture)) }
    }

    @Test("-uiTestNow 2031-11-15 and a dash fixture parse together")
    func nowAndFixture() {
        let options = parse(["-mockFixture", "dashOver", "-uiTestNow", "2031-11-15"])
        #expect(options.fixture == .dashOver)
        #expect(options.nowOverride != nil)
        #expect(options.rejectedArguments.isEmpty)
    }
}
