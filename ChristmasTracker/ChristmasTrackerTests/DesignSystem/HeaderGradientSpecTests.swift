//
//  HeaderGradientSpecTests.swift
//  ChristmasTrackerTests
//
//  DSH1b-S1: the dashboard header background (design language 3.1 and 4). Brand-green gradient with
//  on-primary words in light mode, a tinted dark green with the text color in dark mode, and a faint
//  motif at 16% opacity. Every pair that sits on the gradient is measured at its worst stop, with and
//  without the motif under the words.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Header gradient spec Tests")
struct HeaderGradientSpecTests {

    @Test("The on-primary token is #FFFFFF in light and #0F1A17 in dark, in the colorset onPrimaryColor")
    func onPrimaryToken() {
        #expect(ThemeToken.onPrimary.colorsetName == "onPrimaryColor")
        #expect(ThemeTokenTable.rgb(.onPrimary, .light).hex == "#FFFFFF")
        #expect(ThemeTokenTable.rgb(.onPrimary, .dark).hex == "#0F1A17")
    }

    @Test("The motif is 16% opacity")
    func motifOpacity() {
        #expect(HeaderGradientSpec.motifOpacity == 0.16)
    }

    @Test("Light words are on-primary, dark words are the text color")
    func wordTokens() {
        #expect(HeaderGradientSpec.textToken(.light) == .onPrimary)
        #expect(HeaderGradientSpec.textToken(.dark) == .textPrimary)
    }

    @Test("The gradient has two stops, top then bottom, in both modes", arguments: ThemeMode.allCases)
    func stopCount(mode: ThemeMode) {
        #expect(HeaderGradientSpec.stops(mode).count == 2)
    }

    @Test("Light: the top stop is the brand green")
    func lightTopIsBrandGreen() {
        #expect(HeaderGradientSpec.stops(.light)[0] == ThemeTokenTable.rgb(.primary, .light))
    }

    @Test("Dark: both stops are dark tints of the brand green, darker than the page's surface tint")
    func darkStopsAreDark() {
        let page = ThemeTokenTable.rgb(.backgroundPrimary, .dark)
        for stop in HeaderGradientSpec.stops(.dark) {
            // Dark green: the green channel leads, and the stop is much closer to the page than to the brand green.
            #expect(stop.green > stop.red && stop.green > stop.blue, "\(stop.hex)")
            #expect(ThemeContrast.ratio(stop, page) < 2.0, "\(stop.hex) is not a dark tint")
        }
    }

    @Test("Header words reach 4.5:1 on the worst stop, light and dark", arguments: ThemeMode.allCases)
    func wordsOnWorstStop(mode: ThemeMode) {
        let words = HeaderGradientSpec.textRGB(mode)
        let ratios = HeaderGradientSpec.stops(mode).map { ThemeContrast.ratio(words, $0) }
        let worst = ratios.min() ?? 0
        #expect(worst >= 4.5, "\(ThemeTestSupport.modeName(mode)) worst stop \(String(format: "%.2f", worst))")
    }

    @Test("Header words reach 4.5:1 with the motif under them (worst stop)", arguments: ThemeMode.allCases)
    func wordsOverMotif(mode: ThemeMode) {
        let words = HeaderGradientSpec.textRGB(mode)
        let ratios = HeaderGradientSpec.stops(mode).map { stop in
            ThemeContrast.ratio(words, ThemeBlend.blend(words, over: stop, opacity: HeaderGradientSpec.motifOpacity))
        }
        let worst = ratios.min() ?? 0
        #expect(worst >= 4.5, "\(ThemeTestSupport.modeName(mode)) worst stop with motif \(String(format: "%.2f", worst))")
    }

    @Test("On-primary against the brand green stop, light: at least 4.5:1")
    func onPrimaryOnPrimaryLight() {
        let ratio = ThemeContrast.ratio(ThemeTokenTable.rgb(.onPrimary, .light), ThemeTokenTable.rgb(.primary, .light))
        #expect(ratio >= 4.5, "\(ratio)")
    }

    @Test("On-primary against the brand green fill, dark: at least 4.5:1 (chips and pressed fills)")
    func onPrimaryOnPrimaryDark() {
        let ratio = ThemeContrast.ratio(ThemeTokenTable.rgb(.onPrimary, .dark), ThemeTokenTable.rgb(.primary, .dark))
        #expect(ratio >= 4.5, "\(ratio)")
    }

    @Test("The quiet pill words and the plus icon keep their contrast on their own fills", arguments: ThemeMode.allCases)
    func pillAndPlus(mode: ThemeMode) {
        let pill = ThemeContrast.ratio(ThemeTokenTable.rgb(.textPrimary, mode), ThemeTokenTable.rgb(.backgroundSecondary, mode))
        #expect(pill >= 4.5, "quiet pill \(pill)")
        let plus = ThemeContrast.ratio(ThemeTokenTable.rgb(.primary, mode), ThemeTokenTable.rgb(.surface, mode))
        #expect(plus >= 4.5, "plus icon \(plus)")
        let gold = ThemeStatusLabelTable.rgb(ThemeStatusLabelTable.label(onFill: .statusPartial, mode: mode), mode)
        let emphasized = ThemeContrast.ratio(gold, ThemeTokenTable.rgb(.statusPartial, mode))
        #expect(emphasized >= 4.5, "emphasized pill \(emphasized)")
    }
}
