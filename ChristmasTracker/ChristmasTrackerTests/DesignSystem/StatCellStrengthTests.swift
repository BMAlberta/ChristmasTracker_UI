//
//  StatCellStrengthTests.swift
//  ChristmasTrackerTests
//
//  LST1-5a: the stronger metric tint (26% light, 22% dark) and the stat cell strength. Strong cells mix the
//  number 30% toward the text colour. Contrast rows for bought and spent, both modes. Prints CONTRASTLST1A rows.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("StatCell strength Tests")
struct StatCellStrengthTests {

    private func text(_ mode: ThemeMode) -> ThemeRGB { ThemeTokenTable.rgb(.textPrimary, mode) }

    @Test("The strong tint is 26% in light and 22% in dark; the standard tint is unchanged")
    func tintValues() {
        #expect(ThemeTint.metricStrong(.light) == 0.26)
        #expect(ThemeTint.metricStrong(.dark) == 0.22)
        #expect(ThemeTint.metric == 0.12)
    }

    @Test("The strong tint pair is the metric colour at the strong opacity over the surface", arguments: MetricColor.allCases)
    func strongTintPair(metric: MetricColor) {
        for mode in ThemeMode.allCases {
            let surface = ThemeTokenTable.rgb(.surface, mode)
            let expected = ThemeBlend.blend(metric.pair.rgb(mode), over: surface, opacity: ThemeTint.metricStrong(mode))
            #expect(metric.strongTintPair.rgb(mode) == expected)
        }
    }

    @Test("The strong number is the metric colour mixed 30% toward text", arguments: MetricColor.allCases)
    func strongNumber(metric: MetricColor) {
        for mode in ThemeMode.allCases {
            let expected = ThemeBlend.blend(text(mode), over: metric.pair.rgb(mode), opacity: 0.3)
            #expect(metric.strongNumberPair.rgb(mode) == expected)
        }
    }

    @Test("A cell is standard unless it says otherwise, and its fill and number follow the strength")
    func strengthOnState() {
        let standard = StatCellState(label: "Bought", value: "5", subLine: "gifts", metric: .bought, tone: .normal)
        let strong = StatCellState(
            label: "Bought", value: "5", subLine: "gifts", metric: .bought, tone: .normal, strength: .strong
        )
        #expect(standard.strength == .standard)
        #expect(strong.strength == .strong)
        for mode in ThemeMode.allCases {
            #expect(standard.fillPair.rgb(mode) == MetricColor.bought.tintPair.rgb(mode))
            #expect(standard.numberPair.rgb(mode) == MetricColor.bought.pair.rgb(mode))
            #expect(strong.fillPair.rgb(mode) == MetricColor.bought.strongTintPair.rgb(mode))
            #expect(strong.numberPair.rgb(mode) == MetricColor.bought.strongNumberPair.rgb(mode))
        }
    }

    @Test("Warn and alert cells ignore the strength: same fill and number as before")
    func warnAndAlertUnchanged() {
        for tone in [StatTone.warn, .alert] {
            let strong = StatCellState(
                label: "Budget", value: "$1.00", subLine: "x", metric: .budget, tone: tone, strength: .strong
            )
            for mode in ThemeMode.allCases {
                #expect(strong.fillPair.rgb(mode) == tone.fillPair(metric: .budget).rgb(mode))
                #expect(strong.numberPair.rgb(mode) == tone.numberPair(metric: .budget).rgb(mode))
            }
        }
    }

    @Test("Strength does not change what VoiceOver reads")
    func accessibilityUnchanged() {
        let standard = StatCellState(label: "Spent", value: "$5.00", subLine: "this year", metric: .spent, tone: .normal)
        let strong = StatCellState(
            label: "Spent", value: "$5.00", subLine: "this year", metric: .spent, tone: .normal, strength: .strong
        )
        #expect(standard.accessibilityLabel == strong.accessibilityLabel)
    }

    @Test("Number on the strong tint reaches 3:1 (large bold text) and text on it reaches 4.5:1, bought and spent",
          arguments: [MetricColor.bought, .spent])
    func contrast(metric: MetricColor) {
        #expect(AppTextRole.amount.spec.size >= 18.66)
        for mode in ThemeMode.allCases {
            let fill = metric.strongTintPair.rgb(mode)
            let number = ThemeContrast.ratio(metric.strongNumberPair.rgb(mode), fill)
            #expect(number >= 3.0, "\(metric) number \(ThemeTestSupport.modeName(mode)) \(number)")
            let words = ThemeContrast.ratio(text(mode), fill)
            #expect(words >= 4.5, "\(metric) text \(ThemeTestSupport.modeName(mode)) \(words)")
        }
    }

    @Test("Report: strong tint contrast rows")
    func printRows() {
        for mode in ThemeMode.allCases {
            for metric in [MetricColor.bought, .spent] {
                let fill = metric.strongTintPair.rgb(mode)
                let number = metric.strongNumberPair.rgb(mode)
                let n = String(format: "%.2f", ThemeContrast.ratio(number, fill))
                let t = String(format: "%.2f", ThemeContrast.ratio(text(mode), fill))
                let m = ThemeTestSupport.modeName(mode)
                print("CONTRASTLST1A|\(metric.rawValue) strong number|\(m)|\(number.hex)|\(fill.hex)|\(n)")
                print("CONTRASTLST1A|text on \(metric.rawValue) strong cell|\(m)|\(text(mode).hex)|\(fill.hex)|\(t)")
            }
        }
    }
}
