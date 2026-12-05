//
//  DashboardReview13Tests.swift
//  ChristmasTrackerTests
//
//  DSH1 review 13: the first tab is titled "Lists", and the item bar fills with the bought metric color
//  rather than the person hue.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard review 13")
struct DashboardReview13Tests {

    @Test("The first tab is titled Lists")
    func firstTabTitle() {
        #expect(TabSelection.lists.title == "Lists")
        #expect(TabSelection.allCases.first == .lists)
    }

    @Test("The item bar fills with MetricColor.bought, whatever the entry hue")
    func barFillIsBought() {
        #expect(DashboardItemsBar.fillMetric == MetricColor.bought)
        // The bar takes no hue, so a person-hued and an own entry build the same bar.
        let hued = DashboardItemsBar(bought: 3, total: 10)
        let own = DashboardItemsBar(bought: 3, total: 10)
        #expect(hued.bought == own.bought)
    }

    @Test("POLISH1 A2: the legend swatch for Bought fills with MetricColor.bought, not the person hue")
    func legendSwatchIsBought() {
        #expect(DashboardLegendItem.filledMetric == MetricColor.bought)
        #expect(DashboardLegendItem.filledMetric == DashboardItemsBar.fillMetric)
    }

    @Test("POLISH1 A2: the legend takes no hue, so it cannot draw the person color")
    func legendTakesNoHue() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let path = "Features/Dashboard/Components/DashboardCardView.swift"
        let source = try #require(tree.source(path), "missing \(path)")
        #expect(!source.contains("DashboardLegendItem(text: DashboardCardWords.legend(\"Bought\", count: counts.purchasedCount), filled: true, hue: hue)"))
        #expect(!source.contains("hue?.color ?? Color.primaryColor"))
    }
}
