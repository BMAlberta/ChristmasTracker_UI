//
//  ItemStatePillState.swift
//  ChristmasTracker
//
//  LST1-5b: the pure look of an item pill (spec 02 section 5.3): words, icon, fill, outline and the label
//  colour. Surprise uses the surprise metric colour (never a person hue) with a dashed outline, a sparkle
//  and the word. Words are the text colour, except on the gold gifted fill in dark mode, where the dark
//  label of the status table is the one that reaches 4.5:1.
//

import CoreGraphics
import Foundation

nonisolated enum ItemStatePillOutline: Equatable, Sendable {
    case none, solid, dashed
}

/// Main actor by the project default: it reads the main actor radius token.
struct ItemStatePillState: Equatable, Sendable {
    let pill: ListItemPill

    init(_ pill: ListItemPill) {
        self.pill = pill
    }

    /// Pills are 8pt (design language section 4).
    static let cornerRadius = AppRadius.pill
    /// Dash and gap lengths of the surprise outline.
    static let dashPattern: [CGFloat] = AppSize.pillDashPattern

    var text: String { pill.text }
    /// The words are the label; the icon is decorative.
    var accessibilityLabel: String { pill.text }

    var iconName: String? {
        switch pill {
        case .partial: return nil
        case .boughtByYou, .alreadyBought, .gifted: return AppIcons.check
        case .surprise: return AppIcons.surprise
        case .wrapped: return AppIcons.gift
        }
    }

    var fillPair: ThemeColorPair {
        switch pill {
        case .partial: return ThemeColorPair(token: .surface)
        case .boughtByYou: return MetricColor.bought.tintPair
        case .alreadyBought: return ThemeColorPair(token: .backgroundSecondary)
        case .surprise: return MetricColor.surprise.tintPair
        case .wrapped: return MetricColor.wrap.tintPair
        case .gifted: return ThemeColorPair(token: .highlight)
        }
    }

    var labelPair: ThemeColorPair {
        guard pill == .gifted else { return ThemeColorPair(token: .textPrimary) }
        return ThemeColorPair(
            light: ThemeTokenTable.rgb(.textPrimary, .light),
            dark: ThemeTokenTable.rgb(.backgroundPrimary, .dark)
        )
    }

    var outline: ItemStatePillOutline {
        switch pill {
        case .partial: return .solid
        case .surprise: return .dashed
        default: return .none
        }
    }

    var outlinePair: ThemeColorPair? {
        switch pill {
        case .partial: return ThemeColorPair(token: .textMuted)
        case .surprise: return MetricColor.surprise.pair
        default: return nil
        }
    }
}
