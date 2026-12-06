//
//  PersonHue.swift
//  ChristmasTracker
//
//  DSH-1: the eight person hues of design language 3.2 (identity colors), their assignment order,
//  and the avatar tile styles. Hues colour avatar tiles and bars beside a name only; never a number
//  or a status. Which person gets which hue is decided elsewhere (DSH-2).
//

import SwiftUI

nonisolated enum PersonHue: String, CaseIterable, Sendable {
    case c1, c2, c3, c4, c5, c6, c7, c8

    /// The order in which new people receive a hue. Separate from the ids; wraps after eight.
    static let assignmentOrder: [PersonHue] = [.c1, .c5, .c4, .c2, .c3, .c6, .c7, .c8]

    var displayName: String {
        switch self {
        case .c1: return "Blue"
        case .c2: return "Cocoa"
        case .c3: return "Teal"
        case .c4: return "Plum"
        case .c5: return "Olive"
        case .c6: return "Indigo"
        case .c7: return "Slate"
        case .c8: return "Violet"
        }
    }

    var pair: ThemeColorPair {
        switch self {
        case .c1: return ThemeColorPair(lightHex: "#2B5F8A", darkHex: "#7DB4DE")
        case .c2: return ThemeColorPair(lightHex: "#7A5230", darkHex: "#D3AE98")
        case .c3: return ThemeColorPair(lightHex: "#1F6F78", darkHex: "#6CC3CB")
        case .c4: return ThemeColorPair(lightHex: "#6D3A6E", darkHex: "#C998CA")
        case .c5: return ThemeColorPair(lightHex: "#566A1C", darkHex: "#B5C46A")
        case .c6: return ThemeColorPair(lightHex: "#4A4A9A", darkHex: "#A5A5E6")
        case .c7: return ThemeColorPair(lightHex: "#475569", darkHex: "#A9B7C9")
        case .c8: return ThemeColorPair(lightHex: "#7D4FA0", darkHex: "#C2A0E0")
        }
    }

    /// The hue at 16% over the surface (avatar tile fill).
    var tintPair: ThemeColorPair { pair.overSurface(opacity: ThemeTint.person) }

    /// Full hue (initial, bars, chart slices).
    var color: Color { pair.color }

    /// Tinted tile fill.
    var tintColor: Color { tintPair.color }
}

/// Which colors an avatar tile uses: a person hue, or brand green for your own list.
nonisolated enum AvatarTileStyle: Equatable, Sendable {
    case person(PersonHue)
    case own

    var initialPair: ThemeColorPair {
        switch self {
        case .person(let hue): return hue.pair
        case .own: return ThemeColorPair(token: .primary)
        }
    }

    var tintPair: ThemeColorPair {
        initialPair.overSurface(opacity: ThemeTint.person)
    }

    /// The fill the avatar tile is drawn with: the 16% tint, except the own-list tile in dark, which is lifted
    /// one step (POLISH5-3 F7). Bars keep `tintPair`.
    var tileFillPair: ThemeColorPair {
        switch self {
        case .person: return tintPair
        case .own:
            let lifted = initialPair.overSurface(opacity: ThemeTint.ownTileDark)
            return ThemeColorPair(light: tintPair.light, dark: lifted.dark)
        }
    }
}
