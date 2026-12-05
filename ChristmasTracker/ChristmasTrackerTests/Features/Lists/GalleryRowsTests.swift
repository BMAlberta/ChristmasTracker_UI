//
//  GalleryRowsTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-4 (B6, spec 02 section 15 item 5): gallery cards in a row share the height of the tallest. The
//  Gallery is built from rows chunked by the column count (two, one at accessibility sizes), each row an HStack
//  whose cards fill the row height. The chunking is pure and tested here.
//

import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("Gallery rows Tests")
struct GalleryRowsTests {

    private struct Card: Identifiable, Equatable {
        let id: Int
    }

    private func cards(_ count: Int) -> [Card] {
        (0..<count).map { Card(id: $0) }
    }

    @Test("Five cards in two columns make rows of 2, 2 and 1, the last padded with one empty slot")
    func twoColumns() {
        let rows = GalleryLayout.rows(of: cards(5), columnCount: 2)
        #expect(rows.map { $0.items.map(\.id) } == [[0, 1], [2, 3], [4]])
        #expect(rows.map(\.emptySlots) == [0, 0, 1])
    }

    @Test("An even count has no empty slot")
    func evenCount() {
        let rows = GalleryLayout.rows(of: cards(4), columnCount: 2)
        #expect(rows.count == 2)
        #expect(rows.allSatisfy { $0.emptySlots == 0 })
    }

    @Test("One column makes one card per row")
    func oneColumn() {
        let rows = GalleryLayout.rows(of: cards(3), columnCount: 1)
        #expect(rows.map { $0.items.map(\.id) } == [[0], [1], [2]])
        #expect(rows.allSatisfy { $0.emptySlots == 0 })
    }

    @Test("No cards make no rows, and a bad column count is treated as one")
    func edges() {
        #expect(GalleryLayout.rows(of: cards(0), columnCount: 2).isEmpty)
        #expect(GalleryLayout.rows(of: cards(2), columnCount: 0).count == 2)
    }

    @Test("A row's id is its first card's id, so it stays stable when later cards change")
    func stableRowIds() {
        let rows = GalleryLayout.rows(of: cards(5), columnCount: 2)
        #expect(rows.map(\.id) == [0, 2, 4])
    }

    @Test("The column rule drives the chunking: two at regular sizes, one at accessibility sizes")
    func followsTheColumnRule() {
        #expect(GalleryLayout.rows(of: cards(4), columnCount: GalleryLayout.columnCount(dynamicTypeSize: .large)).count == 2)
        #expect(
            GalleryLayout.rows(of: cards(4), columnCount: GalleryLayout.columnCount(dynamicTypeSize: .accessibility5)).count == 4
        )
    }

    @Test("The groups view draws the Gallery as lazy rows and the card fills the row height")
    func viewsUseTheRows() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let groups = ItemSourceScan.codeOnly(
            try #require(tree.source("Features/Lists/Components/ListDetailGroupsView.swift"))
        )
        #expect(groups.contains("GalleryLayout.rows"))
        #expect(groups.contains("LazyVStack"))
        let card = ItemSourceScan.codeOnly(
            try #require(tree.source("Features/Lists/Components/ListDetailGalleryCardView.swift"))
        )
        #expect(card.contains("maxHeight: .infinity"))
    }
}
