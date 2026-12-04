//
//  TagToneCalmNeutralTests.swift
//  ChristmasTrackerTests
//
//  LST1-5a: the calm and neutral tag tones and the Archived and All bought tags.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Tag tone calm and neutral Tests")
struct TagToneCalmNeutralTests {

    @Test("Calm is the bought green at the metric tint over the surface; its default icon is the calm check")
    func calmFill() {
        for mode in ThemeMode.allCases {
            let surface = ThemeTokenTable.rgb(.surface, mode)
            let expected = ThemeBlend.blend(MetricColor.bought.pair.rgb(mode), over: surface, opacity: ThemeTint.metric)
            #expect(TagTone.calm.fillPair.rgb(mode) == expected)
        }
        #expect(TagTone.calm.defaultIcon == AppIcons.calm)
    }

    @Test("Neutral is the secondary background, like quiet, with no default icon")
    func neutralFill() {
        for mode in ThemeMode.allCases {
            #expect(TagTone.neutral.fillPair.rgb(mode) == ThemeTokenTable.rgb(.backgroundSecondary, mode))
        }
        #expect(TagTone.neutral.defaultIcon == nil)
    }

    @Test("Words on every tone, calm and neutral included, are the text colour at 4.5:1", arguments: TagTone.allCases)
    func contrast(tone: TagTone) {
        for mode in ThemeMode.allCases {
            #expect(tone.labelPair.rgb(mode) == ThemeTokenTable.rgb(.textPrimary, mode))
            let ratio = ThemeContrast.ratio(tone.labelPair.rgb(mode), tone.fillPair.rgb(mode))
            #expect(ratio >= 4.5, "\(tone) \(ThemeTestSupport.modeName(mode)) \(ratio)")
        }
    }

    @Test("The calm tone has the two new cases in the list of tones")
    func cases() {
        #expect(TagTone.allCases.contains(.calm))
        #expect(TagTone.allCases.contains(.neutral))
    }

    @Test("Archived is the neutral tone with the clock icon")
    func archived() {
        let tag = TagState.archived
        #expect(tag.text == "Archived")
        #expect(tag.tone == .neutral)
        #expect(tag.resolvedIcon == AppIcons.clock)
        #expect(tag.accessibilityLabel == "Archived")
    }

    @Test("All bought is the calm tone with the calm icon")
    func allBought() {
        let tag = TagState.allBought
        #expect(tag.text == "All bought")
        #expect(tag.tone == .calm)
        #expect(tag.resolvedIcon == AppIcons.calm)
        #expect(tag.accessibilityLabel == "All bought")
    }

    @Test("Report: calm and neutral tag contrast rows")
    func printRows() {
        for mode in ThemeMode.allCases {
            for tone in [TagTone.calm, .neutral] {
                let fg = tone.labelPair.rgb(mode)
                let bg = tone.fillPair.rgb(mode)
                let ratio = String(format: "%.2f", ThemeContrast.ratio(fg, bg))
                print("CONTRASTLST1A|text on \(tone) tag|\(ThemeTestSupport.modeName(mode))|\(fg.hex)|\(bg.hex)|\(ratio)")
            }
        }
    }
}
