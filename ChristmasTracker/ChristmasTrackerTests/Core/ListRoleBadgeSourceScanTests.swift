//
//  ListRoleBadgeSourceScanTests.swift
//  ChristmasTrackerTests
//
//  PAL1-P3: no role badge path uses the gold or cranberry colors, and the badge view draws from
//  the look with tokens only. Comments are stripped before matching.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("ListRoleBadge source scan")
struct ListRoleBadgeSourceScanTests {

    private func code(named name: String) throws -> String {
        let tree = try #require(ItemSourceTree.load(from: #filePath), "Could not find the app source folder")
        let matches = tree.all.filter { $0.lastPathComponent == name }
        #expect(matches.count == 1, "\(name) should exist exactly once, found \(matches.count)")
        let url = try #require(matches.first, "\(name) is missing")
        return ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8))
    }

    private static let banned = [
        "highlightColor", "accentColor", ".highlight", ".accent", "highlightStrong",
        "destructiveColor", "statusWrapped", "statusGifted", "statusPartial"
    ]

    @Test func roleBadgeFileUsesNeitherGoldNorCranberry() throws {
        let source = try code(named: "ListRoleBadge.swift")
        for needle in Self.banned {
            #expect(!source.contains(needle), "ListRoleBadge.swift contains \(needle)")
        }
    }

    // LST1-6c: the two tests of the `ListBadge` view (no gold or cranberry; draws from the look with tokens only)
    // were removed with the view: the new list detail has no role badge (spec 02), and nothing draws the look any more.

    @Test func lookMappingReadsOnlyTheToneNotARole() throws {
        let source = try code(named: "ListRoleBadge.swift")
        let start = try #require(source.range(of: "RoleBadgeLook"), "RoleBadgeLook not found")
        let tail = String(source[start.lowerBound...])
        let roles = try ItemSourceScan.matchingLines(#"\bListRole\b|\bmyRole\b|\brole\b"#, in: tail)
        #expect(roles.isEmpty, "the look region mentions a role at lines \(roles)")
    }
}
