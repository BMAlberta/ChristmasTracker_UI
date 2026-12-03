//
//  ListDetailHeaderLayoutTests.swift
//  ChristmasTrackerTests
//
//  LST1-6b: the pure rules behind the list detail header: which stat cell layouts are tried at each Dynamic Type
//  size and how many cells each row takes, which of the three circle buttons show, and how a stat cell of the
//  content model becomes the shared StatCell state (BY YOU uses the BOUGHT metric colour).
//

import Foundation
import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("List detail header layout Tests")
struct ListDetailHeaderLayoutTests {
    typealias Fx = ListDetailScreenContentFixtures

    // MARK: Stat cell layout

    @Test("Below the accessibility sizes the layouts are tried in order: three across equal, three across natural, two then one, one column")
    func candidatesBelowAccessibility() {
        let sizes: [DynamicTypeSize] = [.xSmall, .small, .medium, .large, .xLarge, .xxLarge, .xxxLarge]
        for size in sizes {
            #expect(
                ListDetailStatLayout.candidates(dynamicTypeSize: size) == [.threeAcrossEqual, .threeAcross, .twoThenOne, .column],
                "\(size)"
            )
        }
    }

    @Test("At every accessibility size the cells are one column and nothing else is tried")
    func candidatesAtAccessibility() {
        let sizes: [DynamicTypeSize] = [
            .accessibility1, .accessibility2, .accessibility3, .accessibility4, .accessibility5
        ]
        for size in sizes {
            #expect(ListDetailStatLayout.candidates(dynamicTypeSize: size) == [.column], "\(size)")
        }
    }

    @Test("Only the first candidate draws equal widths")
    func equalWidthFlag() {
        #expect(ListDetailStatLayout.threeAcrossEqual.usesEqualWidth)
        for layout in [ListDetailStatLayout.threeAcross, .twoThenOne, .column] {
            #expect(!layout.usesEqualWidth, "\(layout)")
        }
        #expect(ListDetailStatLayout.threeAcrossEqual.rowSizes(cellCount: 3) == [3])
    }

    // Natural cell widths in points measured from the over-budget and shopper screenshots at the default size
    // on a 402pt screen (370pt of content width, 8pt between cells). They are measurements, not live layout.
    private static let overBudgetWidths: [CGFloat] = [111, 111, 125]
    private static let shopperWidths: [CGFloat] = [111, 111, 111]
    private static let contentWidth: CGFloat = 370
    private static let gap: CGFloat = 8

    @Test("Shopper cells fit three across at equal widths at the default size")
    func shopperPicksEqual() {
        let layout = ListDetailStatLayout.pick(
            cellWidths: Self.shopperWidths, spacing: Self.gap, available: Self.contentWidth, dynamicTypeSize: .large
        )
        #expect(layout == .threeAcrossEqual)
    }

    @Test("Over budget at the default size picks three across at natural widths, not two rows")
    func overBudgetPicksNatural() {
        let equal = ListDetailStatLayout.threeAcrossEqual.requiredWidth(
            cellWidths: Self.overBudgetWidths, spacing: Self.gap
        )
        #expect(equal > Self.contentWidth, "equal widths would not fit")
        let layout = ListDetailStatLayout.pick(
            cellWidths: Self.overBudgetWidths, spacing: Self.gap, available: Self.contentWidth,
            dynamicTypeSize: .large
        )
        #expect(layout == .threeAcross)
    }

    @Test("When three across does not fit at all the cells wrap to two then one, then to a column")
    func narrowPicksWrapped() {
        let widths: [CGFloat] = [111, 111, 125]
        #expect(ListDetailStatLayout.pick(
            cellWidths: widths, spacing: Self.gap, available: 300, dynamicTypeSize: .xxxLarge
        ) == .twoThenOne)
        #expect(ListDetailStatLayout.pick(
            cellWidths: widths, spacing: Self.gap, available: 200, dynamicTypeSize: .xxxLarge
        ) == .column)
        #expect(ListDetailStatLayout.pick(
            cellWidths: widths, spacing: Self.gap, available: 1000, dynamicTypeSize: .accessibility5
        ) == .column)
    }

    @Test("Row sizes: three across is one row, two then one is two rows, a column is one cell per row")
    func rowSizes() {
        #expect(ListDetailStatLayout.threeAcross.rowSizes(cellCount: 3) == [3])
        #expect(ListDetailStatLayout.twoThenOne.rowSizes(cellCount: 3) == [2, 1])
        #expect(ListDetailStatLayout.column.rowSizes(cellCount: 3) == [1, 1, 1])
    }

    @Test("Row sizes always add up to the cell count and never hold an empty row")
    func rowSizesAddUp() {
        for count in 0...5 {
            for layout in [ListDetailStatLayout.threeAcrossEqual, .threeAcross, .twoThenOne, .column] {
                let sizes = layout.rowSizes(cellCount: count)
                #expect(sizes.reduce(0, +) == count, "\(layout) \(count)")
                #expect(!sizes.contains(0), "\(layout) \(count)")
            }
        }
    }

    @Test("Two then one with fewer than three cells keeps one row of what there is")
    func twoThenOneSmall() {
        #expect(ListDetailStatLayout.twoThenOne.rowSizes(cellCount: 2) == [2])
        #expect(ListDetailStatLayout.twoThenOne.rowSizes(cellCount: 1) == [1])
        #expect(ListDetailStatLayout.threeAcross.rowSizes(cellCount: 0).isEmpty)
    }

    @Test("The avatar sits beside the title below accessibility sizes and above it at them")
    func avatarStacking() {
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge] {
            #expect(!ListDetailHeaderLayout.stacksAvatar(dynamicTypeSize: size), "\(size)")
        }
        for size in [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5] {
            #expect(ListDetailHeaderLayout.stacksAvatar(dynamicTypeSize: size), "\(size)")
        }
    }

    @Test("Cells in one row are as wide as the widest one needs")
    func equalWidth() {
        #expect(ListDetailStatLayout.equalColumnWidth(idealWidths: [80, 80, 130]) == 130)
        #expect(ListDetailStatLayout.equalColumnWidth(idealWidths: [90]) == 90)
        #expect(ListDetailStatLayout.equalColumnWidth(idealWidths: []) == 0)
    }

    // MARK: Header buttons

    private func buttons(_ caps: ListCapabilities, status: ListStatus = .active) -> ListDetailHeaderButtons {
        ListDetailHeaderButtons(actions: ListDetailActions(capabilities: caps, status: status))
    }

    @Test("Back is always there, labelled Back to Lists")
    func backAlways() {
        for caps in [Fx.sighted, Fx.recipient, Fx.viewer, Fx.blindContributor] {
            let back = buttons(caps).back
            #expect(back.label == "Back to Lists")
            #expect(back.identifier == "list.back")
            #expect(back.iconName == AppIcons.back)
        }
    }

    @Test("The menu button shows only when the menu has rows")
    func menuOnlyWithRows() {
        let withRows = ListDetailScreenContentFixtures.sighted
        let leaveOnly = ListDetailActionsFixtures.caps(canLeaveList: true)
        let none = ListDetailActionsFixtures.caps(canSeeGiftActivity: true)

        #expect(buttons(ListDetailActionsFixtures.sightedOwner).menu?.label == "List actions")
        #expect(buttons(ListDetailActionsFixtures.sightedOwner).menu?.identifier == "list.menu")
        #expect(buttons(ListDetailActionsFixtures.sightedOwner).menu?.iconName == AppIcons.menu)
        #expect(buttons(leaveOnly).menu != nil)
        #expect(buttons(none).menu == nil)
        // The shopper fixture can see members, so its menu has a row too.
        #expect(buttons(withRows).menu != nil)
    }

    @Test("The menu button follows the action rows for every persona")
    func menuFollowsActions() {
        let personas: [ListCapabilities] = [
            ListDetailActionsFixtures.sightedOwner, ListDetailActionsFixtures.sightedMember,
            ListDetailActionsFixtures.viewer, ListDetailActionsFixtures.blindOwner,
            ListDetailActionsFixtures.blindCoOwner, ListDetailActionsFixtures.sightedShopper
        ]
        for caps in personas {
            let actions = ListDetailActions(capabilities: caps, status: .active)
            #expect((ListDetailHeaderButtons(actions: actions).menu != nil) == !actions.menuRows.isEmpty)
        }
    }

    @Test("The plus button says Add item, or Add a surprise gift, and is absent without a plus action")
    func plusLabels() {
        #expect(buttons(Fx.sighted).add?.label == "Add item")
        #expect(buttons(Fx.sightedSurprise).add?.label == "Add a surprise gift")
        #expect(buttons(Fx.sighted).add?.identifier == "list.add")
        #expect(buttons(Fx.sighted).add?.iconName == AppIcons.plus)
        #expect(buttons(Fx.viewer).add == nil)
        #expect(buttons(Fx.sighted, status: .archived).add == nil)
        #expect(buttons(Fx.sightedSurprise, status: .archived).add == nil)
    }

    @Test("A blind view never names a surprise on the plus button")
    func blindPlusNeverSurprise() {
        let blindWithOffList = ListDetailActionsFixtures.caps(canAddOffList: true, canCreateItem: true)
        #expect(buttons(blindWithOffList).add?.label == "Add item")
        #expect(buttons(Fx.recipient).add?.label == "Add item")
        #expect(buttons(Fx.blindContributor).add?.label == "Add item")
    }

    // MARK: Stat cell mapping

    private func cells(_ content: ListDetailScreenContent) -> [StatCellState] {
        content.statCells.map { ListDetailStatCellMapping.state(for: $0) }
    }

    private func sightedContent(budget: ListDetailBudget?) -> ListDetailScreenContent {
        let item = ItemFixtures.item(id: "a", status: .purchased, quantityPurchasedByMe: 1)
        return Fx.content(Fx.detail(caps: Fx.sighted), items: [item], budget: budget)
    }

    @Test("BOUGHT and BY YOU use the bought metric colour and SPENT the spent colour, all strong")
    func metricColours() {
        let states = cells(sightedContent(budget: ListDetailBudget(limit: 100, spent: 10)))
        #expect(states.count == 3)
        #expect(states[0].metric == .bought)
        #expect(states[1].metric == .bought)
        #expect(states[2].metric == .spent)
        for state in states {
            #expect(state.strength == .strong)
        }
    }

    @Test("A cell keeps the words and numbers of the content model")
    func cellWords() {
        let content = sightedContent(budget: ListDetailBudget(limit: 100, spent: 10))
        let model = content.statCells
        let states = cells(content)
        for (cell, state) in zip(model, states) {
            #expect(state.label == cell.label)
            #expect(state.value == cell.displayValue)
            #expect(state.displaySubLine == cell.displaySub)
            #expect(state.subLine == cell.sub)
        }
    }

    @Test("Warn and alert cells map to the warn and alert tones, others to normal")
    func tones() {
        let near = cells(sightedContent(budget: ListDetailBudget(limit: 100, spent: 95)))
        #expect(near.map(\.tone) == [.normal, .normal, .warn])
        let over = cells(sightedContent(budget: ListDetailBudget(limit: 100, spent: 130)))
        #expect(over.map(\.tone) == [.normal, .normal, .alert])
        let calm = cells(sightedContent(budget: ListDetailBudget(limit: 100, spent: 10)))
        #expect(calm.map(\.tone) == [.normal, .normal, .normal])
    }

    @Test("Each cell has its own identifier from the spec")
    func identifiers() {
        #expect(ListDetailStatCellMapping.identifier(for: .bought) == "list.stat.bought")
        #expect(ListDetailStatCellMapping.identifier(for: .byYou) == "list.stat.byYou")
        #expect(ListDetailStatCellMapping.identifier(for: .spent) == "list.stat.spent")
    }

    @Test("Every tone of the content model maps to a stat tone")
    func everyToneMaps() {
        let expected: [ListDetailTone: StatTone] = [
            .none: .normal, .calm: .normal, .neutral: .normal, .warn: .warn, .alert: .alert
        ]
        for (tone, stat) in expected {
            #expect(ListDetailStatCellMapping.tone(for: tone) == stat, "\(tone)")
        }
    }
}
