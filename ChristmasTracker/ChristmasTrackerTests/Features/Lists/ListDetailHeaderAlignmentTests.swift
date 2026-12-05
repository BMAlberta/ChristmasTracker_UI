//
//  ListDetailHeaderAlignmentTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-4 (B5, spec 02 section 15 item 5): the avatar tile sits at the top of the title block (the first line),
//  not centred, so a wrapped title does not push the tile down.
//

import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("List detail header alignment Tests")
struct ListDetailHeaderAlignmentTests {

    @Test("Beside the title the avatar aligns to the top")
    func besideTheTitle() {
        #expect(ListDetailHeaderLayout.avatarAlignment == .top)
    }

    @Test("The header draws the title block with that alignment, not a centred one")
    func headerUsesIt() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = try #require(tree.source("Features/Lists/Components/ListDetailHeaderView.swift"))
        let code = ItemSourceScan.codeOnly(source)
        #expect(code.contains("HStackLayout(alignment: ListDetailHeaderLayout.avatarAlignment"))
        #expect(!code.contains("HStackLayout(alignment: .center"))
    }
}
