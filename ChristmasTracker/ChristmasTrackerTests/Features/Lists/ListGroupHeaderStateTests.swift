//
//  ListGroupHeaderStateTests.swift
//  ChristmasTrackerTests
//
//  LST1-5b: the pure state of the item group header (spec 02 section 5): the label with its count, the
//  icon and tint, the surprise note, the identifier. Blind lists get no count.
//

import Foundation
import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("List group header state Tests")
struct ListGroupHeaderStateTests {

    private func make(_ kind: ListDetailGroupKind, count: Int = 3) -> ListGroupHeaderState {
        ListGroupHeaderState(kind: kind, count: count, hue: .c4, recipientName: "Mia", flatTitle: "Your items")
    }

    @Test("Still to buy: cart icon, the person's hue, label with the count")
    func open() {
        let state = make(.open)
        #expect(NonBreakingText.spoken(state.displayText) == "STILL TO BUY · 3")
        #expect(state.iconName == AppIcons.cart)
        #expect(state.tint == .person(.c4))
        #expect(state.note == nil)
        #expect(state.identifier == "list.group.open")
    }

    @Test("Bought: check icon and the bought colour")
    func bought() {
        let state = make(.bought, count: 12)
        #expect(NonBreakingText.spoken(state.displayText) == "BOUGHT · 12")
        #expect(state.iconName == AppIcons.check)
        #expect(state.tint == .bought)
        #expect(state.identifier == "list.group.bought")
    }

    @Test("Surprises: sparkle, the surprise colour and the note naming the recipient")
    func surprises() {
        let state = make(.surprises, count: 1)
        #expect(NonBreakingText.spoken(state.displayText) == "SURPRISES · 1")
        #expect(state.iconName == AppIcons.surprise)
        #expect(state.tint == .surprise)
        #expect(state.note == "Mia can't see these.")
        #expect(state.identifier == "list.group.surprises")
    }

    @Test("Flat group (recipient or viewer): the given title, no count, no note, no state wording")
    func flat() {
        let state = make(.flat, count: 9)
        #expect(state.displayText == "YOUR ITEMS")
        #expect(state.count == nil)
        #expect(state.note == nil)
        #expect(state.tint == .neutral)
        #expect(state.identifier == "list.group.items")
        #expect(!state.displayText.contains("9"))
        #expect(!state.accessibilityLabel.contains("9"))
        let viewer = ListGroupHeaderState(kind: .flat, count: 4, hue: .c1, recipientName: "Mia", flatTitle: "Items")
        #expect(viewer.displayText == "ITEMS")
    }

    @Test("VoiceOver reads the title and the count in words; the note is read after")
    func accessibility() {
        #expect(make(.open).accessibilityLabel == "Still to buy, 3")
        #expect(make(.surprises, count: 2).accessibilityLabel == "Surprises, 2. Mia can't see these.")
        #expect(make(.flat).accessibilityLabel == "Your items")
    }

    @Test("The accessory stacks under the heading at accessibility sizes only")
    func layoutRule() {
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge] {
            #expect(!ListGroupHeaderLayout.stacksAccessory(dynamicTypeSize: size), "\(size)")
        }
        for size in [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5] {
            #expect(ListGroupHeaderLayout.stacksAccessory(dynamicTypeSize: size), "\(size)")
        }
    }

    @Test("F2: the dot of a count stays attached to the word before it, so no line starts with it")
    func dotStaysAttached() {
        let dot = "\u{00A0}· "
        #expect(make(.surprises, count: 3).displayText == "SURPRISES\(dot)3")
        #expect(make(.bought, count: 4).displayText == "BOUGHT\(dot)4")
        #expect(make(.open).displayText == "STILL TO BUY\(dot)3")
        for kind in [ListDetailGroupKind.open, .bought, .surprises] {
            let text = make(kind).displayText
            #expect(!text.contains(" ·"), "\(kind): an ordinary space before the dot can break the line there")
            #expect(!text.hasPrefix("·"))
        }
    }

    @Test("F2: the flat group has no dot and no count")
    func flatHasNoDot() {
        #expect(!make(.flat).displayText.contains("·"))
    }

    @Test("F2: the tile stacks above the label at accessibility sizes so the word keeps the full width")
    func tileStacking() {
        for size in [DynamicTypeSize.xSmall, .large, .xxxLarge] {
            #expect(!ListGroupHeaderLayout.stacksTile(dynamicTypeSize: size), "\(size)")
        }
        for size in [DynamicTypeSize.accessibility1, .accessibility3, .accessibility5] {
            #expect(ListGroupHeaderLayout.stacksTile(dynamicTypeSize: size), "\(size)")
        }
    }

    @Test("F10: the tile follows the text up to 44pt and never passes it; normal sizes stay 24pt")
    @MainActor
    func tileSideIsCapped() {
        #expect(ListGroupHeaderLayout.tileSide(scaled: AppSize.groupTile) == 24)
        #expect(ListGroupHeaderLayout.tileSide(scaled: 30) == 30)
        #expect(ListGroupHeaderLayout.tileSide(scaled: 44) == 44)
        for scaled in [CGFloat(45), 88, 110, 1000] {
            #expect(ListGroupHeaderLayout.tileSide(scaled: scaled) == 44, "\(scaled)")
        }
        #expect(AppSize.groupTileMax == 44)
        #expect(AppRadius.groupTile == 8)
    }

    @Test("F10: the tile has its own identifier next to the group identifier")
    func tileIdentifier() {
        #expect(make(.open).tileIdentifier == "list.group.open.tile")
        #expect(make(.flat).tileIdentifier == "list.group.items.tile")
    }

    @Test("Every group kind has a distinct identifier")
    func identifiers() {
        let kinds: [ListDetailGroupKind] = [.open, .bought, .surprises, .flat]
        #expect(Set(kinds.map { make($0).identifier }).count == 4)
    }

    @Test("Tint colours: the icon is the tint, the tile is the tint at 16% over the surface")
    func tintColours() {
        #expect(ListGroupTint.person(.c2).iconPair == PersonHue.c2.pair)
        #expect(ListGroupTint.bought.iconPair == MetricColor.bought.pair)
        #expect(ListGroupTint.surprise.iconPair == MetricColor.surprise.pair)
        #expect(ListGroupTint.bought.tilePair == MetricColor.bought.pair.overSurface(opacity: ThemeTint.person))
    }
}
