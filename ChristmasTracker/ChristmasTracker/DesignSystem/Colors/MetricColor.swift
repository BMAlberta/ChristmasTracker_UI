//
//  MetricColor.swift
//  ChristmasTracker
//
//  DSH-1: the metric colors of design language 3.3 (meaning, not identity) and the tones of the
//  tag and the stat cell. Metric colors appear on numbers, cells, icons and pills that carry their
//  own label. Text inside any tint is the text color, never the tint color.
//

import SwiftUI

nonisolated enum MetricColor: String, CaseIterable, Sendable {
    case bought, spent, budget, wrap, route
    /// Surprise (hidden from the recipient): always with a dashed outline, a sparkle and the word.
    /// Same hex as the Violet person hue; accepted by the usage rule (design language v2.1).
    case surprise

    var pair: ThemeColorPair {
        switch self {
        case .bought: return ThemeColorPair(lightHex: "#2A7262", darkHex: "#5BB79B")
        case .spent: return ThemeColorPair(lightHex: "#2B5F8A", darkHex: "#7DB4DE")
        case .budget: return ThemeColorPair(lightHex: "#6D3A6E", darkHex: "#C998CA")
        case .wrap: return ThemeColorPair(lightHex: "#7A5230", darkHex: "#D3AE98")
        case .route: return ThemeColorPair(lightHex: "#1F6F78", darkHex: "#6CC3CB")
        case .surprise: return ThemeColorPair(lightHex: "#7D4FA0", darkHex: "#C2A0E0")
        }
    }

    /// The metric color at 12% over the surface (stat cell fill).
    var tintPair: ThemeColorPair { pair.overSurface(opacity: ThemeTint.metric) }

    var color: Color { pair.color }
    var tintColor: Color { tintPair.color }
}

/// Tag tones: quiet (neutral), warn (near a limit), alert (over a limit).
nonisolated enum TagTone: String, CaseIterable, Sendable {
    case quiet, warn, alert

    var fillPair: ThemeColorPair {
        switch self {
        case .quiet: return ThemeColorPair(token: .backgroundSecondary)
        case .warn: return ThemeColorPair(token: .highlight).overSurface(opacity: ThemeTint.warn)
        case .alert: return ThemeColorPair(token: .accent).overSurface(opacity: ThemeTint.alert)
        }
    }

    /// Words on a tag are always the text color.
    var labelPair: ThemeColorPair { ThemeColorPair(token: .textPrimary) }

    var fillColor: Color { fillPair.color }
    var labelColor: Color { labelPair.color }

    /// Icon shown when none is given: warn and alert always carry one.
    var defaultIcon: String? {
        switch self {
        case .quiet: return nil
        case .warn: return AppIcons.warning
        case .alert: return AppIcons.alert
        }
    }
}

/// Stat cell tones: normal, warn, alert.
nonisolated enum StatTone: String, CaseIterable, Sendable {
    case normal, warn, alert

    func fillPair(metric: MetricColor) -> ThemeColorPair {
        switch self {
        case .normal: return metric.tintPair
        case .warn: return TagTone.warn.fillPair
        case .alert: return TagTone.alert.fillPair
        }
    }

    /// The number: metric color when normal, text color when warn (gold is never text), cranberry when alert
    /// (the number is large bold text, so it needs 3:1).
    func numberPair(metric: MetricColor) -> ThemeColorPair {
        switch self {
        case .normal: return metric.pair
        case .warn: return ThemeColorPair(token: .textPrimary)
        case .alert: return ThemeColorPair(token: .accent)
        }
    }

    var icon: String? {
        switch self {
        case .normal: return nil
        case .warn: return AppIcons.warning
        case .alert: return AppIcons.alert
        }
    }

    /// The words that carry the tone.
    var word: String? {
        switch self {
        case .normal: return nil
        case .warn: return "Near limit"
        case .alert: return "Over budget"
        }
    }
}
