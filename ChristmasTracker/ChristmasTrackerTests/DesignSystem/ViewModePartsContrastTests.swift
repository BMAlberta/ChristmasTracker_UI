//
//  ViewModePartsContrastTests.swift
//  ChristmasTrackerTests
//
//  LST1-5c: contrast rows for the view mode switch, computed from the real colours in both modes. The
//  icons are graphics, so 3:1. The switch sits on a card (the surface).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("View mode parts contrast Tests")
struct ViewModePartsContrastTests {

    private func ratio(_ foreground: ThemeColorPair, _ background: ThemeColorPair, _ mode: ThemeMode) -> Double {
        ThemeContrast.ratio(foreground.rgb(mode), background.rgb(mode))
    }

    @Test("The selected icon is at least 3:1 on its tinted segment")
    func selectedIcon() {
        for mode in ThemeMode.allCases {
            let value = ratio(ViewModeSwitchStyle.selectedIconPair, ViewModeSwitchStyle.selectedFillPair, mode)
            #expect(value >= 3.0, "\(ThemeTestSupport.modeName(mode)) \(value)")
        }
    }

    @Test("The unselected icon is at least 3:1 on the card surface, and on the pressed fill")
    func idleIcon() {
        for mode in ThemeMode.allCases {
            let onSurface = ratio(ViewModeSwitchStyle.idleIconPair, ViewModeSwitchStyle.surfacePair, mode)
            #expect(onSurface >= 3.0, "\(ThemeTestSupport.modeName(mode)) \(onSurface)")
            let onPressed = ratio(ViewModeSwitchStyle.idleIconPair, ViewModeSwitchStyle.selectedFillPair, mode)
            #expect(onPressed >= 3.0, "pressed \(ThemeTestSupport.modeName(mode)) \(onPressed)")
        }
    }

    @Test("The selected segment is told from the surface by its icon colour and the selected trait, not fill alone")
    func selectedVersusIdle() {
        for mode in ThemeMode.allCases {
            let selected = ViewModeSwitchStyle.selectedIconPair.rgb(mode)
            let idle = ViewModeSwitchStyle.idleIconPair.rgb(mode)
            #expect(selected != idle, "\(ThemeTestSupport.modeName(mode))")
        }
    }

    @Test("Report: view mode switch contrast rows")
    func printRows() {
        func row(_ name: String, _ fg: ThemeColorPair, _ bg: ThemeColorPair) {
            for mode in ThemeMode.allCases {
                let value = String(format: "%.2f", ratio(fg, bg, mode))
                let modeName = ThemeTestSupport.modeName(mode)
                print("CONTRASTLST1C|\(name)|\(modeName)|\(fg.rgb(mode).hex)|\(bg.rgb(mode).hex)|\(value)")
            }
        }
        row("selected icon", ViewModeSwitchStyle.selectedIconPair, ViewModeSwitchStyle.selectedFillPair)
        row("idle icon", ViewModeSwitchStyle.idleIconPair, ViewModeSwitchStyle.surfacePair)
        row("idle icon, pressed", ViewModeSwitchStyle.idleIconPair, ViewModeSwitchStyle.selectedFillPair)
    }
}
