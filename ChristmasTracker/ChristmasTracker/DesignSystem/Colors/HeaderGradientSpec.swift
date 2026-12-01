//
//  HeaderGradientSpec.swift
//  ChristmasTracker
//
//  DSH1b-S1: the header background as pure data (design language 3.1 and 4). Light: the brand green
//  deepening toward the bottom, with on-primary words. Dark: a tinted dark green (the brand green at
//  low opacity over the page color) with the text color on top. A faint motif sits at 16% opacity in
//  the words' color. Tests measure the words against every stop, also with the motif under them.
//

import SwiftUI

nonisolated enum HeaderGradientSpec {

    /// The motif's opacity.
    static let motifOpacity = 0.16

    /// How much of the brand green stays in the light bottom stop (the rest is the text color).
    private static let lightBottomShare = 0.70
    /// Brand green over the page color, top and bottom stops of the dark header.
    private static let darkTopShare = 0.30
    private static let darkBottomShare = 0.16

    /// Top stop, then bottom stop.
    static func stops(_ mode: ThemeMode) -> [ThemeRGB] {
        let primary = ThemeTokenTable.rgb(.primary, mode)
        switch mode {
        case .light:
            let deep = ThemeBlend.blend(primary, over: ThemeTokenTable.rgb(.textPrimary, mode), opacity: lightBottomShare)
            return [primary, deep]
        case .dark:
            let page = ThemeTokenTable.rgb(.backgroundPrimary, mode)
            return [
                ThemeBlend.blend(primary, over: page, opacity: darkTopShare),
                ThemeBlend.blend(primary, over: page, opacity: darkBottomShare)
            ]
        }
    }

    /// The token of the words on the header.
    static func textToken(_ mode: ThemeMode) -> ThemeToken {
        switch mode {
        case .light: return .onPrimary
        case .dark: return .textPrimary
        }
    }

    static func textRGB(_ mode: ThemeMode) -> ThemeRGB {
        ThemeTokenTable.rgb(textToken(mode), mode)
    }

    // MARK: SwiftUI

    /// The two stops as colors that follow the appearance.
    static let topColor = ThemeColorPair(light: stops(.light)[0], dark: stops(.dark)[0]).color
    static let bottomColor = ThemeColorPair(light: stops(.light)[1], dark: stops(.dark)[1]).color

    /// Words, icons and the motif on the header.
    static let textColor = ThemeColorPair(light: textRGB(.light), dark: textRGB(.dark)).color

    /// The motif: the words' color at `motifOpacity`.
    static let motifColor = textColor.opacity(motifOpacity)
}
