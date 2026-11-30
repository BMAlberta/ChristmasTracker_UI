//
//  MetricColorTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: the five metric colours (design language 3.3), their tints, and the contrast of text and
//  numbers on the stat cell and tag tints. Prints a CONTRASTDSH1 table to the test log.
//

import Testing
@testable import ChristmasTracker

@Suite("MetricColor Tests")
struct MetricColorTests {

    static let expected: [MetricColor: (light: String, dark: String)] = [
        .bought: ("#2A7262", "#5BB79B"),
        .spent: ("#2B5F8A", "#7DB4DE"),
        .budget: ("#6D3A6E", "#C998CA"),
        .wrap: ("#7A5230", "#D3AE98"),
        .route: ("#1F6F78", "#6CC3CB"),
        .surprise: ("#7D4FA0", "#C2A0E0")
    ]

    @Test("Each metric colour has the documented light and dark value", arguments: MetricColor.allCases)
    func values(metric: MetricColor) throws {
        let want = try #require(Self.expected[metric])
        #expect(metric.pair.light.hex == want.light)
        #expect(metric.pair.dark.hex == want.dark)
    }

    @Test("There are six metric colours, surprise included")
    func count() {
        #expect(MetricColor.allCases.count == 6)
    }

    @Test("Surprise has the same hex as the Violet person hue (accepted by the usage rule)")
    func surpriseMatchesViolet() {
        #expect(MetricColor.surprise.pair == PersonHue.c8.pair)
    }

    @Test("Surprise text on its tint is the text colour and passes 4.5:1 in both modes")
    func surpriseText() {
        for mode in ThemeMode.allCases {
            let ratio = ThemeContrast.ratio(ThemeTokenTable.rgb(.textPrimary, mode), MetricColor.surprise.tintPair.rgb(mode))
            #expect(ratio >= 4.5, "surprise \(mode) \(ratio)")
        }
    }

    @Test("A metric tint is the colour at 12% over the surface")
    func tint() {
        #expect(ThemeTint.metric == 0.12)
        for metric in MetricColor.allCases {
            for mode in ThemeMode.allCases {
                let surface = ThemeTokenTable.rgb(.surface, mode)
                #expect(metric.tintPair.rgb(mode) == ThemeBlend.blend(metric.pair.rgb(mode), over: surface, opacity: 0.12))
            }
        }
    }

    @Test("The three dashboard metric numbers pass AA (4.5:1) on their tinted cells in both modes")
    func metricNumbersOnTints() {
        for metric in [MetricColor.bought, .spent, .budget] {
            for mode in ThemeMode.allCases {
                let ratio = ThemeContrast.ratio(metric.pair.rgb(mode), metric.tintPair.rgb(mode))
                #expect(ratio >= 4.5, "\(metric.rawValue) \(mode) \(ratio)")
            }
        }
    }

    @Test("Text on every metric tint is the text colour and passes 4.5:1", arguments: MetricColor.allCases)
    func textOnTints(metric: MetricColor) {
        for mode in ThemeMode.allCases {
            let text = ThemeTokenTable.rgb(.textPrimary, mode)
            #expect(ThemeContrast.ratio(text, metric.tintPair.rgb(mode)) >= 4.5)
        }
    }

    @Test("Blending: opacity 0 is the background, 1 is the foreground, 0.5 is the midpoint")
    func blend() {
        let fg = ThemeRGB(red: 200, green: 100, blue: 0)
        let bg = ThemeRGB(red: 0, green: 100, blue: 200)
        #expect(ThemeBlend.blend(fg, over: bg, opacity: 0) == bg)
        #expect(ThemeBlend.blend(fg, over: bg, opacity: 1) == fg)
        #expect(ThemeBlend.blend(fg, over: bg, opacity: 0.5) == ThemeRGB(red: 100, green: 100, blue: 100))
    }
}
