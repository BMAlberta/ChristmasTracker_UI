//
//  TagRadiusAndContrastTests.swift
//  ChristmasTrackerTests
//
//  DSH1b-S3 (spec 12, decision 9): the tag radius is 10 (design language section 4: pills 8, tags 10), and the
//  colour pairs the review accepted are pinned with their floors, using the real token values:
//  - text on the gold-tint warn tag and warn stat cell: 4.5:1 in light and dark;
//  - Indigo in dark mode on its 16% tint: at least 4.5 (measured 4.57);
//  - the own-list initial (brand green) in dark mode on its 16% tint: at least 3.0 (large text; measured 3.73).
//  Floors, not exact values: a later palette tweak that stays above the floor does not break these.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Tag radius and accepted contrast Tests")
struct TagRadiusAndContrastTests {

    // MARK: - Radius

    @Test("The tag radius is the AppRadius.tag token, 10")
    func tagRadiusValue() {
        #expect(Tag.cornerRadius == AppRadius.tag)
        #expect(Tag.cornerRadius == 10)
        #expect(AppRadius.pill == 8, "pills (the countdown pill) stay at 8")
    }

    @Test("Tag.swift draws its background with AppRadius.tag, not the pill radius")
    func tagSourceUsesTagToken() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = try #require(tree.source("DesignSystem/Components/Tag.swift"))
        let code = ItemSourceScan.codeOnly(source)
        #expect(code.contains("AppRadius.tag"))
        #expect(!code.contains("AppRadius.pill"))
    }

    // MARK: - Warn tag and warn cell

    @Test("Text on the warn tag (gold tint) reaches 4.5:1 in light and dark", arguments: ThemeMode.allCases)
    func warnTag(mode: ThemeMode) {
        let ratio = ThemeContrast.ratio(TagTone.warn.labelPair.rgb(mode), TagTone.warn.fillPair.rgb(mode))
        #expect(ratio >= 4.5, "warn tag \(ThemeTestSupport.modeName(mode)) \(String(format: "%.2f", ratio))")
    }

    @Test("Text on the warn stat cell (gold tint) reaches 4.5:1 in light and dark, number and words", arguments: ThemeMode.allCases)
    func warnCell(mode: ThemeMode) {
        let fill = StatTone.warn.fillPair(metric: .budget).rgb(mode)
        let words = ThemeContrast.ratio(ThemeTokenTable.rgb(.textPrimary, mode), fill)
        #expect(words >= 4.5, "warn cell words \(ThemeTestSupport.modeName(mode)) \(String(format: "%.2f", words))")
        let number = ThemeContrast.ratio(StatTone.warn.numberPair(metric: .budget).rgb(mode), fill)
        #expect(number >= 4.5, "warn cell number \(ThemeTestSupport.modeName(mode)) \(String(format: "%.2f", number))")
    }

    @Test("The warn tag and the warn cell share the same gold tint", arguments: ThemeMode.allCases)
    func warnFillsMatch(mode: ThemeMode) {
        #expect(StatTone.warn.fillPair(metric: .budget).rgb(mode) == TagTone.warn.fillPair.rgb(mode))
    }

    // MARK: - Accepted hue and own-list contrast

    @Test("Indigo in dark mode: initial on its 16% tint is at least 4.5:1 (accepted at 4.57)")
    func indigoDark() {
        let hue = PersonHue.c6
        let ratio = ThemeContrast.ratio(hue.pair.rgb(.dark), hue.tintPair.rgb(.dark))
        #expect(ratio >= 4.5, "Indigo dark \(String(format: "%.2f", ratio))")
    }

    @Test("The own-list initial in dark mode is at least 3:1 on its 16% tint (large text; accepted at 3.73)")
    func ownInitialDark() {
        let style = AvatarTileStyle.own
        let ratio = ThemeContrast.ratio(style.initialPair.rgb(.dark), style.tintPair.rgb(.dark))
        #expect(ratio >= 3.0, "own initial dark \(String(format: "%.2f", ratio))")
        // The initial is the avatar's headline role: 22pt, weight 800, large text, so 3:1 is the bar.
        #expect(AppTextRole.headline.spec.size >= 18.66)
        #expect(AppTextRole.headline.spec.weight.rawValue >= 700)
    }

    @Test("Every person hue initial on its tint reaches 3:1 (large text) in both modes", arguments: PersonHue.allCases)
    func everyHueLargeText(hue: PersonHue) {
        for mode in ThemeMode.allCases {
            let ratio = ThemeContrast.ratio(hue.pair.rgb(mode), hue.tintPair.rgb(mode))
            #expect(ratio >= 3.0, "\(hue.displayName) \(ThemeTestSupport.modeName(mode)) \(String(format: "%.2f", ratio))")
        }
    }

    // MARK: - Copy

    @Test("Over-limit tag copy is 'Over by $X', never '$X over'")
    func overByCopy() {
        let tag = TagState.overBy(30, currencyCode: "USD", locale: Locale(identifier: "en_US"))
        #expect(tag.text == "Over by $30.00")
        #expect(!tag.text.hasSuffix(" over"))
        #expect(tag.text.hasPrefix("Over by "))
    }
}
