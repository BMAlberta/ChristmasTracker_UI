//
//  TagTileColorsTests.swift
//  ChristmasTrackerTests
//
//  POLISH5-3 (Q4): when a tag replaces the initial in a Dashboard Rows tile, the tile takes the TAG's tone.
//  Warn: the gold tag fill with a dark icon. Alert: the cranberry tint with a cranberry icon. Gold is never an
//  icon colour. Tones without status colour keep the person hue (no mapping).
//

import Testing
@testable import ChristmasTracker

@Suite("Tag tile colors")
struct TagTileColorsTests {

    @Test("Warn takes the warn tag fill with the dark text colour as the icon")
    func warnMapping() throws {
        let colors = try #require(TagTileColors(tone: .warn))
        #expect(colors.fillPair == TagTone.warn.fillPair)
        #expect(colors.iconPair == ThemeColorPair(token: .textPrimary))
    }

    @Test("Alert takes the cranberry tint with a cranberry icon")
    func alertMapping() throws {
        let colors = try #require(TagTileColors(tone: .alert))
        #expect(colors.fillPair == TagTone.alert.fillPair)
        #expect(colors.iconPair == ThemeColorPair(token: .accent))
    }

    @Test("Gold is never an icon colour")
    func goldIsNeverTheIcon() {
        let gold = ThemeColorPair(token: .highlight)
        for tone in TagTone.allCases {
            if let colors = TagTileColors(tone: tone) {
                #expect(colors.iconPair != gold, "\(tone)")
            }
        }
    }

    @Test("Tones without status colour keep the person hue", arguments: [TagTone.quiet, .calm, .neutral])
    func otherTonesHaveNoMapping(tone: TagTone) {
        #expect(TagTileColors(tone: tone) == nil)
    }

    @Test("The icon reaches 3:1 on its tile fill in both modes")
    func iconContrast() throws {
        for tone in [TagTone.warn, .alert] {
            let colors = try #require(TagTileColors(tone: tone))
            for mode in ThemeMode.allCases {
                let ratio = ThemeContrast.ratio(colors.iconPair.rgb(mode), colors.fillPair.rgb(mode))
                #expect(ratio >= 3.0, "\(tone) \(ThemeTestSupport.modeName(mode)) \(ratio)")
            }
        }
    }
}
