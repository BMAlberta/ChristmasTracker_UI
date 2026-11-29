//
//  AccessibilityIDTests.swift
//  ChristmasTrackerTests
//
//  UT1b (criterion B): the only allowed way to build an identifier from a data id.
//

import Testing
@testable import ChristmasTracker

@Suite("Accessibility ID Tests")
struct AccessibilityIDTests {

    @Test("make joins the base and the id with a dot")
    func format() {
        #expect(AccessibilityID.make("dashboard.listRow", id: "mock-list-child") == "dashboard.listRow.mock-list-child")
    }

    @Test("an empty id still appends the separator")
    func emptyID() {
        #expect(AccessibilityID.make("dashboard.listRow", id: "") == "dashboard.listRow.")
    }

    @Test("ids with dots and spaces are not altered")
    func idsUnchanged() {
        #expect(AccessibilityID.make("list.row", id: "a.b.c") == "list.row.a.b.c")
        #expect(AccessibilityID.make("list.row", id: "has space") == "list.row.has space")
        #expect(AccessibilityID.make("list.row", id: " lead and trail ") == "list.row. lead and trail ")
    }

    @Test("the base is not altered")
    func baseUnchanged() {
        #expect(AccessibilityID.make("a.b", id: "x") == "a.b.x")
    }

    @Test("the same inputs give the same identifier")
    func deterministic() {
        #expect(AccessibilityID.make("row", id: "1") == AccessibilityID.make("row", id: "1"))
        #expect(AccessibilityID.make("row", id: "1") != AccessibilityID.make("row", id: "2"))
    }
}
