//
//  ItemStatePillStateTests.swift
//  ChristmasTrackerTests
//
//  LST1-5b: the pure state of the item pill: words, icon, fill, outline and label colours per pill case
//  (spec 02 section 5.3, design language 5.5).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Item state pill state Tests")
struct ItemStatePillStateTests {

    private let allPills: [ListItemPill] = [
        .partial(bought: 2, of: 3), .boughtByYou, .alreadyBought, .surprise, .wrapped, .gifted
    ]

    @Test("The words are the pill's words and are the accessibility label")
    func words() {
        for pill in allPills {
            let state = ItemStatePillState(pill)
            #expect(state.text == pill.text)
            #expect(state.accessibilityLabel == pill.text)
        }
        #expect(ItemStatePillState(.partial(bought: 2, of: 3)).text == "2 of 3 bought")
    }

    @Test("Icons: check for bought by you, already bought and gifted; sparkle for surprise; gift for wrapped; none for partial")
    func icons() {
        #expect(ItemStatePillState(.boughtByYou).iconName == AppIcons.check)
        #expect(ItemStatePillState(.alreadyBought).iconName == AppIcons.check)
        #expect(ItemStatePillState(.gifted).iconName == AppIcons.check)
        #expect(ItemStatePillState(.surprise).iconName == AppIcons.surprise)
        #expect(ItemStatePillState(.wrapped).iconName == AppIcons.gift)
        #expect(ItemStatePillState(.partial(bought: 1, of: 2)).iconName == nil)
    }

    @Test("Partial is outlined (solid) on the surface; no other pill but surprise has an outline")
    func partialOutline() {
        let state = ItemStatePillState(.partial(bought: 1, of: 4))
        #expect(state.outline == .solid)
        #expect(state.outlinePair == ThemeColorPair(token: .textMuted))
        #expect(state.fillPair == ThemeColorPair(token: .surface))
        for pill in [ListItemPill.boughtByYou, .alreadyBought, .wrapped, .gifted] {
            let other = ItemStatePillState(pill)
            #expect(other.outline == .none)
            #expect(other.outlinePair == nil)
        }
    }

    @Test("Surprise is a dashed outline with the surprise metric colour and its tint, never a person hue token")
    func surprise() {
        let state = ItemStatePillState(.surprise)
        #expect(state.outline == .dashed)
        #expect(state.outlinePair == MetricColor.surprise.pair)
        #expect(state.fillPair == MetricColor.surprise.tintPair)
    }

    @Test("Fills: bought by you is the bought tint, already bought is neutral, wrapped is the wrap tint, gifted is gold")
    func fills() {
        #expect(ItemStatePillState(.boughtByYou).fillPair == MetricColor.bought.tintPair)
        #expect(ItemStatePillState(.alreadyBought).fillPair == ThemeColorPair(token: .backgroundSecondary))
        #expect(ItemStatePillState(.wrapped).fillPair == MetricColor.wrap.tintPair)
        #expect(ItemStatePillState(.gifted).fillPair == ThemeColorPair(token: .highlight))
    }

    @Test("Words are the text colour on every pill but gifted in dark, where gold needs the dark label")
    func labels() {
        let text = ThemeColorPair(token: .textPrimary)
        for pill in allPills where pill != .gifted {
            #expect(ItemStatePillState(pill).labelPair == text)
        }
        let gifted = ItemStatePillState(.gifted).labelPair
        #expect(gifted.light == text.light)
        #expect(gifted.dark == ThemeTokenTable.rgb(.backgroundPrimary, .dark))
    }

    @Test("The pill radius is the pill token (8)")
    func radius() {
        #expect(ItemStatePillState.cornerRadius == AppRadius.pill)
        #expect(ItemStatePillState.cornerRadius == 8)
    }

    @Test("The dash pattern is two positive lengths")
    func dash() {
        #expect(ItemStatePillState.dashPattern.count == 2)
        #expect(ItemStatePillState.dashPattern.allSatisfy { $0 > 0 })
    }
}
