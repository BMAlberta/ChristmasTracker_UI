//
//  ToneColorTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: tag and stat cell tones. Text on a tag is always the text colour; contrast of every pair
//  is measured. Prints CONTRASTDSH1 rows (all pairs, both modes) so the report can quote them.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Tone colour Tests")
struct ToneColorTests {

    private func text(_ mode: ThemeMode) -> ThemeRGB { ThemeTokenTable.rgb(.textPrimary, mode) }

    @Test("Tag label is the text colour for every tone", arguments: TagTone.allCases)
    func tagLabelIsText(tone: TagTone) {
        for mode in ThemeMode.allCases {
            #expect(tone.labelPair.rgb(mode) == text(mode), "\(tone) \(mode)")
        }
    }

    @Test("Tag text reaches 4.5:1 on its fill in both modes", arguments: TagTone.allCases)
    func tagContrast(tone: TagTone) {
        for mode in ThemeMode.allCases {
            let ratio = ThemeContrast.ratio(tone.labelPair.rgb(mode), tone.fillPair.rgb(mode))
            #expect(ratio >= 4.5, "\(tone) \(mode) \(ratio)")
        }
    }

    @Test("Tag fills: quiet is the secondary background, warn is gold at 30%, alert is cranberry at 16%")
    func tagFills() {
        for mode in ThemeMode.allCases {
            let surface = ThemeTokenTable.rgb(.surface, mode)
            #expect(TagTone.quiet.fillPair.rgb(mode) == ThemeTokenTable.rgb(.backgroundSecondary, mode))
            #expect(TagTone.warn.fillPair.rgb(mode)
                    == ThemeBlend.blend(ThemeTokenTable.rgb(.highlight, mode), over: surface, opacity: ThemeTint.warn))
            #expect(TagTone.alert.fillPair.rgb(mode)
                    == ThemeBlend.blend(ThemeTokenTable.rgb(.accent, mode), over: surface, opacity: ThemeTint.alert))
        }
        #expect(ThemeTint.warn == 0.30)
        #expect(ThemeTint.alert == 0.16)
    }

    @Test("Warn and alert tags carry an icon; the quiet tag has none by default")
    func tagIcons() {
        #expect(TagTone.quiet.defaultIcon == nil)
        #expect(TagTone.warn.defaultIcon == AppIcons.warning)
        #expect(TagTone.alert.defaultIcon == AppIcons.alert)
    }

    @Test("Stat cell number colour: metric for normal, text for warn, cranberry for alert")
    func numberColours() {
        for mode in ThemeMode.allCases {
            for metric in MetricColor.allCases {
                #expect(StatTone.normal.numberPair(metric: metric).rgb(mode) == metric.pair.rgb(mode))
                #expect(StatTone.warn.numberPair(metric: metric).rgb(mode) == text(mode))
                #expect(StatTone.alert.numberPair(metric: metric).rgb(mode) == ThemeTokenTable.rgb(.accent, mode))
            }
        }
    }

    @Test("Stat cell fill: metric tint for normal, gold at 30% for warn, cranberry at 16% for alert")
    func cellFills() {
        for mode in ThemeMode.allCases {
            let surface = ThemeTokenTable.rgb(.surface, mode)
            for metric in MetricColor.allCases {
                #expect(StatTone.normal.fillPair(metric: metric).rgb(mode) == metric.tintPair.rgb(mode))
            }
            #expect(StatTone.warn.fillPair(metric: .budget).rgb(mode)
                    == ThemeBlend.blend(ThemeTokenTable.rgb(.highlight, mode), over: surface, opacity: ThemeTint.warn))
            #expect(StatTone.alert.fillPair(metric: .budget).rgb(mode)
                    == ThemeBlend.blend(ThemeTokenTable.rgb(.accent, mode), over: surface, opacity: ThemeTint.alert))
        }
    }

    @Test("Every cell number passes AA, or 3:1 when it is large bold text (the amount role is 22pt, weight 800)")
    func cellNumberContrast() {
        // Large text: 18.66pt bold or larger.
        #expect(AppTextRole.amount.spec.size >= 18.66)
        #expect(AppTextRole.amount.spec.weight.rawValue >= 700)
        for tone in StatTone.allCases {
            for mode in ThemeMode.allCases {
                for metric in [MetricColor.bought, .spent, .budget] {
                    let ratio = ThemeContrast.ratio(tone.numberPair(metric: metric).rgb(mode), tone.fillPair(metric: metric).rgb(mode))
                    let floor = tone == .alert ? 3.0 : 4.5
                    #expect(ratio >= floor, "\(tone) \(metric) \(mode) \(ratio)")
                }
            }
        }
    }

    @Test("Cell caps label and sub line use the text colour and reach 4.5:1 on every cell fill")
    func cellTextContrast() {
        for tone in StatTone.allCases {
            for mode in ThemeMode.allCases {
                for metric in [MetricColor.bought, .spent, .budget] {
                    let ratio = ThemeContrast.ratio(text(mode), tone.fillPair(metric: metric).rgb(mode))
                    #expect(ratio >= 4.5, "\(tone) \(metric) \(mode) \(ratio)")
                }
            }
        }
    }

    @Test("Report: measured contrast table")
    func printTable() {
        var rows: [String] = []
        for mode in ThemeMode.allCases {
            let m = ThemeTestSupport.modeName(mode)
            for hue in PersonHue.assignmentOrder {
                rows.append(row("hue initial \(hue.rawValue) \(hue.displayName) on 16% tint", m, hue.pair.rgb(mode), hue.tintPair.rgb(mode)))
            }
            for metric in [MetricColor.bought, .spent, .budget] {
                rows.append(row("\(metric.rawValue) number on its 12% cell", m, metric.pair.rgb(mode), metric.tintPair.rgb(mode)))
                rows.append(row("text on \(metric.rawValue) 12% cell", m, text(mode), metric.tintPair.rgb(mode)))
            }
            for tone in [StatTone.warn, .alert] {
                rows.append(row("budget number on \(tone) cell", m, tone.numberPair(metric: .budget).rgb(mode), tone.fillPair(metric: .budget).rgb(mode)))
                rows.append(row("text on \(tone) cell", m, text(mode), tone.fillPair(metric: .budget).rgb(mode)))
            }
            for tone in TagTone.allCases {
                rows.append(row("text on \(tone) tag", m, tone.labelPair.rgb(mode), tone.fillPair.rgb(mode)))
            }
        }
        for line in rows { print("CONTRASTDSH1|\(line)") }
        #expect(rows.count == 2 * (8 + 6 + 4 + 3))
    }

    private func row(_ name: String, _ mode: String, _ fg: ThemeRGB, _ bg: ThemeRGB) -> String {
        "\(name)|\(mode)|\(fg.hex)|\(bg.hex)|\(String(format: "%.2f", ThemeContrast.ratio(fg, bg)))"
    }
}
