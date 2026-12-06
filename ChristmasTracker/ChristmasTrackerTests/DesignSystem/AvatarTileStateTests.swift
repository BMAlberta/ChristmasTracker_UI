//
//  AvatarTileStateTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: the pure view state of the avatar tile: the initial is always present, the own-list
//  variant is brand green, and the tile is decorative for accessibility (the name is read nearby).
//

import CoreGraphics
import Testing
@testable import ChristmasTracker

@Suite("AvatarTileState Tests")
struct AvatarTileStateTests {

    @Test("The initial is the first letter of the name, uppercased")
    func initialFromName() {
        #expect(AvatarTileState.initial(from: "tommy") == "T")
        #expect(AvatarTileState.initial(from: "  Jordan Lee") == "J")
        #expect(AvatarTileState.initial(from: "émile") == "É")
    }

    @Test("A name that is empty falls back to a question mark, so the tile never shows nothing")
    func initialFallback() {
        #expect(AvatarTileState.initial(from: "") == "?")
        #expect(AvatarTileState.initial(from: "   ") == "?")
    }

    @Test("A person tile uses the hue and always carries an initial")
    func personTile() {
        let tile = AvatarTileState(name: "Tommy", style: .person(.c5))
        #expect(tile.initial == "T")
        #expect(tile.style == .person(.c5))
        #expect(tile.isDecorative)
    }

    @Test("A tile built with an empty name still shows an initial")
    func alwaysInitial() {
        #expect(!AvatarTileState(name: "", style: .person(.c1)).initial.isEmpty)
    }

    @Test("A person tile takes its colours from the hue", arguments: PersonHue.allCases)
    func hueColours(hue: PersonHue) {
        let style = AvatarTileStyle.person(hue)
        for mode in ThemeMode.allCases {
            #expect(style.initialPair.rgb(mode) == hue.pair.rgb(mode))
            #expect(style.tintPair.rgb(mode) == hue.tintPair.rgb(mode))
        }
    }

    @Test("The own-list tile is brand green at 16% over the surface")
    func ownTile() {
        for mode in ThemeMode.allCases {
            let primary = ThemeTokenTable.rgb(.primary, mode)
            let surface = ThemeTokenTable.rgb(.surface, mode)
            #expect(AvatarTileStyle.own.initialPair.rgb(mode) == primary)
            #expect(AvatarTileStyle.own.tintPair.rgb(mode) == ThemeBlend.blend(primary, over: surface, opacity: 0.16))
        }
    }

    @Test("POLISH5-3 (F7): the own-list tile fill is lifted in dark and unchanged in light")
    func ownTileFillIsLiftedInDark() {
        let primary = ThemeTokenTable.rgb(.primary, .dark)
        let surface = ThemeTokenTable.rgb(.surface, .dark)
        #expect(ThemeTint.ownTileDark > ThemeTint.person)
        #expect(AvatarTileStyle.own.tileFillPair.light == AvatarTileStyle.own.tintPair.light)
        #expect(AvatarTileStyle.own.tileFillPair.dark == ThemeBlend.blend(primary, over: surface, opacity: ThemeTint.ownTileDark))
        let lifted = ThemeContrast.ratio(AvatarTileStyle.own.tileFillPair.rgb(.dark), surface)
        let before = ThemeContrast.ratio(AvatarTileStyle.own.tintPair.rgb(.dark), surface)
        #expect(lifted > before, "lifted \(lifted) before \(before)")
        // The initial or icon stays readable on the lifted fill (large bold: 3:1).
        let icon = ThemeContrast.ratio(AvatarTileStyle.own.initialPair.rgb(.dark), AvatarTileStyle.own.tileFillPair.rgb(.dark))
        #expect(icon >= 3.0, "icon on lifted tile \(icon)")
    }

    @Test("POLISH5-3 (F7): person tiles keep their 16% fill", arguments: PersonHue.allCases)
    func personTileFillUnchanged(hue: PersonHue) {
        #expect(AvatarTileStyle.person(hue).tileFillPair == AvatarTileStyle.person(hue).tintPair)
    }

    @Test("The own-list initial reaches 4.5:1 in light mode and 3:1 (large bold initial) in dark mode")
    func ownContrast() {
        // Measured: dark brand green #4FA58A on its 16% tint is 3.73:1. The design language does not claim a
        // figure for the own tile; the initial is 22pt weight 800, large text, so 3:1 is the bar. Reported.
        let light = ThemeContrast.ratio(AvatarTileStyle.own.initialPair.rgb(.light), AvatarTileStyle.own.tintPair.rgb(.light))
        let dark = ThemeContrast.ratio(AvatarTileStyle.own.initialPair.rgb(.dark), AvatarTileStyle.own.tintPair.rgb(.dark))
        #expect(light >= 4.5, "own light \(light)")
        #expect(dark >= 3.0, "own dark \(dark)")
        #expect(AppTextRole.headline.spec.size >= 18.66)
        print("CONTRASTDSH1|own list initial on 16% tint|light|\(light)|dark|\(dark)")
    }

    @Test("The tile is 40pt by default with a 14pt radius")
    func geometry() {
        #expect(AppSize.avatar == 40)
        #expect(AppRadius.avatar == 14)
    }
}
