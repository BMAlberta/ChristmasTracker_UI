//
//  ItemPartsTokenTests.swift
//  ChristmasTrackerTests
//
//  LST1-5b: the size and radius tokens of the item parts live in AppSize and AppRadius.
//

import CoreGraphics
import Testing
@testable import ChristmasTracker

@Suite("Item parts token Tests")
struct ItemPartsTokenTests {

    @Test("Group tile, pill outline, dash and priority glyph tokens")
    func sizes() {
        #expect(AppSize.groupTile == 24)
        #expect(AppSize.pillOutlineWidth == 1)
        #expect(AppSize.pillDashPattern == [4, 3])
        #expect(AppSize.priorityBarWidth == 4)
        #expect(AppSize.priorityBarGap == 2)
        let heights = [AppSize.priorityBarShort, AppSize.priorityBarMedium, AppSize.priorityBarTall]
        #expect(heights == [8, 12, 16])
    }

    @Test("The 24pt group tile has its own radius: 13 on 24pt would be a circle")
    func groupTileRadius() {
        #expect(AppRadius.groupTile == 8)
        #expect(AppRadius.groupTile * 2 < AppSize.groupTile)
        #expect(AppRadius.tile * 2 >= AppSize.groupTile)
    }

    @Test("The state types read the tokens")
    func statesUseTokens() {
        #expect(PriorityBarsState.barHeights == [AppSize.priorityBarShort, AppSize.priorityBarMedium, AppSize.priorityBarTall])
        #expect(PriorityBarsState.barWidth == AppSize.priorityBarWidth)
        #expect(PriorityBarsState.barGap == AppSize.priorityBarGap)
        #expect(ItemStatePillState.dashPattern == AppSize.pillDashPattern)
    }
}
