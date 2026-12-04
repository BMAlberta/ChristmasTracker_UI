//
//  ItemPartsContrastTests.swift
//  ChristmasTrackerTests
//
//  LST1-5b: contrast rows for every new foreground and background pair of the item parts, computed from the
//  real colours in both modes. Words are 4.5:1; outlines, icons and bars are graphics at 3:1.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Item parts contrast Tests")
struct ItemPartsContrastTests {

    private let pills: [ListItemPill] = [
        .partial(bought: 2, of: 3), .boughtByYou, .alreadyBought, .surprise, .wrapped, .gifted
    ]

    private func ratio(_ foreground: ThemeColorPair, _ background: ThemeColorPair, _ mode: ThemeMode) -> Double {
        ThemeContrast.ratio(foreground.rgb(mode), background.rgb(mode))
    }

    private func token(_ token: ThemeToken) -> ThemeColorPair { ThemeColorPair(token: token) }

    @Test("Pill words are at least 4.5:1 on every pill fill, light and dark")
    func pillWords() {
        for pill in pills {
            let state = ItemStatePillState(pill)
            for mode in ThemeMode.allCases {
                let value = ratio(state.labelPair, state.fillPair, mode)
                #expect(value >= 4.5, "\(pill) \(ThemeTestSupport.modeName(mode)) \(value)")
            }
        }
    }

    @Test("Pill outlines (partial, surprise) are at least 3:1 against their own fill, and against the surface they sit on")
    func pillOutlines() {
        for pill in pills {
            let state = ItemStatePillState(pill)
            guard let outline = state.outlinePair else { continue }
            for mode in ThemeMode.allCases {
                let onFill = ratio(outline, state.fillPair, mode)
                #expect(onFill >= 3.0, "\(pill) on fill \(ThemeTestSupport.modeName(mode)) \(onFill)")
                let onSurface = ratio(outline, token(.surface), mode)
                #expect(onSurface >= 3.0, "\(pill) on surface \(ThemeTestSupport.modeName(mode)) \(onSurface)")
            }
        }
    }

    @Test("Filled priority bars are at least 3:1 against the empty bars; empty bars are decorative")
    func priorityFilledVersusEmpty() {
        // The empty bar is the hue at 16% over the surface: it is a faint track, not information. The word and
        // the filled count carry the priority, so the empty tint needs no 3:1 against the surface; what matters
        // is that a filled bar can be told from an empty one.
        for hue in PersonHue.allCases {
            let state = PriorityBarsState(priority: .medium, hue: hue)
            for mode in ThemeMode.allCases {
                let value = ratio(state.filledPair, state.emptyPair, mode)
                #expect(value >= 3.0, "\(hue) \(ThemeTestSupport.modeName(mode)) \(value)")
            }
        }
    }

    @Test("The toast fill is at least 3:1 against the page background")
    func toastFillOnPage() {
        for mode in ThemeMode.allCases {
            let value = ratio(ToastStyle.fillPair, token(.backgroundPrimary), mode)
            #expect(value >= 3.0, "\(ThemeTestSupport.modeName(mode)) \(value)")
        }
    }

    @Test("Filled priority bars are at least 3:1 on the surface for every person hue")
    func priorityBars() {
        for hue in PersonHue.allCases {
            let state = PriorityBarsState(priority: .high, hue: hue)
            for mode in ThemeMode.allCases {
                let value = ratio(state.filledPair, token(.surface), mode)
                #expect(value >= 3.0, "\(hue) \(ThemeTestSupport.modeName(mode)) \(value)")
            }
        }
    }

    @Test("The priority word (muted text) is at least 4.5:1 on the surface")
    func priorityWord() {
        for mode in ThemeMode.allCases {
            let value = ratio(PriorityBarsState.wordPair, token(.surface), mode)
            #expect(value >= 4.5, "\(ThemeTestSupport.modeName(mode)) \(value)")
        }
    }

    private var tints: [ListGroupTint] {
        PersonHue.allCases.map { ListGroupTint.person($0) } + [.bought, .surprise, .neutral]
    }

    @Test("Group header icons are at least 3:1 on their tile")
    func groupIcons() {
        for tint in tints {
            for mode in ThemeMode.allCases {
                let value = ratio(tint.iconPair, tint.tilePair, mode)
                #expect(value >= 3.0, "\(tint) \(ThemeTestSupport.modeName(mode)) \(value)")
            }
        }
    }

    @Test("Group header label and note are at least 4.5:1 on the page background")
    func groupWords() {
        for mode in ThemeMode.allCases {
            let value = ratio(ListGroupHeaderState.wordPair, token(.backgroundPrimary), mode)
            #expect(value >= 4.5, "\(ThemeTestSupport.modeName(mode)) \(value)")
        }
    }

    @Test("Toast words are at least 4.5:1 on the toast fill")
    func toastWords() {
        for mode in ThemeMode.allCases {
            let value = ratio(ToastStyle.labelPair, ToastStyle.fillPair, mode)
            #expect(value >= 4.5, "\(ThemeTestSupport.modeName(mode)) \(value)")
        }
    }

    @Test("Report: item parts contrast rows")
    func printRows() {
        func row(_ name: String, _ fg: ThemeColorPair, _ bg: ThemeColorPair) {
            for mode in ThemeMode.allCases {
                let value = String(format: "%.2f", ratio(fg, bg, mode))
                let modeName = ThemeTestSupport.modeName(mode)
                print("CONTRASTLST1B|\(name)|\(modeName)|\(fg.rgb(mode).hex)|\(bg.rgb(mode).hex)|\(value)")
            }
        }
        for pill in pills {
            let state = ItemStatePillState(pill)
            row("words on \(pill)", state.labelPair, state.fillPair)
            if let outline = state.outlinePair { row("outline of \(pill)", outline, token(.surface)) }
        }
        row("priority word", PriorityBarsState.wordPair, token(.surface))
        row("group words", ListGroupHeaderState.wordPair, token(.backgroundPrimary))
        for tint in tints { row("group icon \(tint)", tint.iconPair, tint.tilePair) }
        row("toast words", ToastStyle.labelPair, ToastStyle.fillPair)
    }
}
