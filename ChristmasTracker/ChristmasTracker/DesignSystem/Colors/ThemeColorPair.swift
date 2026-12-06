//
//  ThemeColorPair.swift
//  ChristmasTracker
//
//  DSH-1: a light/dark pair of opaque sRGB colors as pure data, the blend that turns a color at a
//  low opacity into the opaque color it makes over a surface, and the SwiftUI Color that follows the
//  appearance. Tints are pre-blended so the contrast of every pair can be measured exactly.
//

import SwiftUI
import UIKit

/// Opacities used for tints (a color over the surface).
nonisolated enum ThemeTint {
    /// Person hue behind an avatar initial.
    static let person = 0.16
    /// POLISH5-3 (F7): the own-list (brand green) tile in dark, lifted one step so it reads against the card at
    /// the largest text size. Light keeps `person`.
    static let ownTileDark = 0.24
    /// Metric color behind a stat cell.
    static let metric = 0.12
    /// Stronger metric tint behind a strong stat cell: 26% in light, 22% in dark (LST1-5a).
    static func metricStrong(_ mode: ThemeMode) -> Double {
        switch mode {
        case .light: return 0.26
        case .dark: return 0.22
        }
    }
    /// Gold behind a warn tag or cell (gold is only ever a fill behind text-colored words).
    static let warn = 0.30
    /// Cranberry behind an alert tag or cell.
    static let alert = 0.16
}

nonisolated enum ThemeBlend {

    /// `foreground` at `opacity` (0...1) over an opaque `background`, rounded to bytes.
    static func blend(_ foreground: ThemeRGB, over background: ThemeRGB, opacity: Double) -> ThemeRGB {
        func mix(_ top: Int, _ bottom: Int) -> Int {
            Int((opacity * Double(top) + (1 - opacity) * Double(bottom)).rounded())
        }
        return ThemeRGB(
            red: mix(foreground.red, background.red),
            green: mix(foreground.green, background.green),
            blue: mix(foreground.blue, background.blue)
        )
    }
}

nonisolated struct ThemeColorPair: Equatable, Sendable {
    let light: ThemeRGB
    let dark: ThemeRGB

    init(light: ThemeRGB, dark: ThemeRGB) {
        self.light = light
        self.dark = dark
    }

    init(lightHex: String, darkHex: String) {
        self.light = ThemeRGB(hex: lightHex) ?? ThemeRGB(red: 0, green: 0, blue: 0)
        self.dark = ThemeRGB(hex: darkHex) ?? ThemeRGB(red: 0, green: 0, blue: 0)
    }

    /// A theme token as a pair.
    init(token: ThemeToken) {
        self.init(light: ThemeTokenTable.rgb(token, .light), dark: ThemeTokenTable.rgb(token, .dark))
    }

    func rgb(_ mode: ThemeMode) -> ThemeRGB {
        switch mode {
        case .light: return light
        case .dark: return dark
        }
    }

    /// This pair at `opacity` over the surface token, per mode.
    func overSurface(opacity: Double) -> ThemeColorPair {
        ThemeColorPair(
            light: ThemeBlend.blend(light, over: ThemeTokenTable.rgb(.surface, .light), opacity: opacity),
            dark: ThemeBlend.blend(dark, over: ThemeTokenTable.rgb(.surface, .dark), opacity: opacity)
        )
    }

    /// The SwiftUI color that switches with the appearance.
    var color: Color {
        let light = self.light
        let dark = self.dark
        return Color(uiColor: UIColor { traits in
            let rgb = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat(rgb.red) / 255, green: CGFloat(rgb.green) / 255,
                blue: CGFloat(rgb.blue) / 255, alpha: 1
            )
        })
    }
}
