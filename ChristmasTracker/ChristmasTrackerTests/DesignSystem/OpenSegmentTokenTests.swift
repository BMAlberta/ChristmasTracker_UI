//
//  OpenSegmentTokenTests.swift
//  ChristmasTrackerTests
//
//  POLISH2-3 (R5): the open (unbought) progress segments and the legend "Open" swatch have their own token.
//  Light mode is the border value (unchanged); dark mode is one step lighter. The global border token is
//  untouched, and the dashboard bar and legend draw the new token, not the border.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Open segment token Tests")
struct OpenSegmentTokenTests {

    @Test("R5: light mode is unchanged (equals the border), dark mode is lighter than the border")
    func values() {
        #expect(ThemeTokenTable.rgb(.openSegment, .light) == ThemeTokenTable.rgb(.border, .light))
        #expect(ThemeTokenTable.rgb(.border, .dark).hex == "#2C3F3A")
        // POLISH3-3 (R5): a larger step, #3D5750 (1.81:1 on the card) to #567B71 (3.02:1 on the card).
        #expect(ThemeTokenTable.rgb(.openSegment, .dark).hex == "#567B71")
    }

    @Test("POLISH3-3 R5: the dark open segment is at least 3:1 against the card surface and the page, and quieter than filled")
    func reachesNonTextContrast() {
        let segment = ThemeTokenTable.rgb(.openSegment, .dark)
        let card = ThemeContrast.ratio(segment, ThemeTokenTable.rgb(.surface, .dark))
        let page = ThemeContrast.ratio(segment, ThemeTokenTable.rgb(.backgroundPrimary, .dark))
        #expect(card >= 3.0, "card \(card)")
        #expect(page >= 3.0, "page \(page)")
        // Still clearly quieter than the filled bought segment.
        let filled = MetricColor.bought.pair.rgb(.dark)
        let filledOnCard = ThemeContrast.ratio(filled, ThemeTokenTable.rgb(.surface, .dark))
        #expect(card < filledOnCard - 2.0, "open \(card) filled \(filledOnCard)")
        #expect(ThemeContrast.relativeLuminance(segment) < ThemeContrast.relativeLuminance(filled))
    }

    @Test("R5: the dark open segment contrasts more with the dark surface than the border did")
    func contrastImproves() {
        let surface = ThemeTokenTable.rgb(.surface, .dark)
        let old = ThemeContrast.ratio(ThemeTokenTable.rgb(.border, .dark), surface)
        let new = ThemeContrast.ratio(ThemeTokenTable.rgb(.openSegment, .dark), surface)
        #expect(new > old + 0.3, "old \(old) new \(new)")
    }

    @Test("R5: AppColors has an openSegmentColor accessor")
    func accessor() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = ItemSourceScan.codeOnly(try #require(tree.source("DesignSystem/Colors/AppColors.swift")))
        #expect(source.contains(#"static let openSegmentColor = Color("openSegmentColor")"#))
    }

    @Test("R5: the dashboard bar segments and the legend swatch use openSegmentColor, not borderColor")
    func dashboardUsesToken() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = ItemSourceScan.codeOnly(
            try #require(tree.source("Features/Dashboard/Components/DashboardCardView.swift")))
        #expect(!source.contains("borderColor"), "a segment still draws the border token")
        let uses = source.components(separatedBy: "openSegmentColor").count - 1
        #expect(uses == 3, "legend swatch, segment and continuous track: \(uses)")
    }
}
