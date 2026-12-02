//
//  ListDetailSkeletonSpecTests.swift
//  ChristmasTrackerTests
//
//  LST1-5c / spec 02 section 7: the loading state is a header skeleton (title block, sentence) and three
//  skeleton groups, read by VoiceOver as one busy element.
//

import Testing
@testable import ChristmasTracker

@Suite("List detail skeleton spec Tests")
struct ListDetailSkeletonSpecTests {

    @Test("three skeleton groups with at least one row each")
    func shape() {
        #expect(ListDetailSkeletonSpec.groupCount == 3)
        #expect(ListDetailSkeletonSpec.rowsPerGroup >= 1)
    }

    @Test("the busy label says what is loading and the identifier is list.loading")
    func labelAndIdentifier() {
        #expect(ListDetailSkeletonSpec.accessibilityLabel == "Loading list")
        #expect(ListDetailSkeletonSpec.identifier == "list.loading")
    }

    @Test("the skeleton does not collide with the Dashboard's loading identifier")
    func distinctFromDashboard() {
        #expect(ListDetailSkeletonSpec.identifier != "dashboard.loading")
    }
}
