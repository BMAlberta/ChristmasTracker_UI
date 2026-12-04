//
//  StatCellState.swift
//  ChristmasTracker
//
//  DSH-1: the pure view state of a stat cell. Plain values in, words out: the caller decides the
//  strings and the tone; this type decides what VoiceOver reads and which icon and words carry the
//  tone (never colour alone).
//

import Foundation

/// How strongly a normal cell is tinted: standard (12%) or strong (26% light, 22% dark, number mixed toward text).
nonisolated enum StatStrength: String, CaseIterable, Sendable {
    case standard, strong
}

nonisolated struct StatCellState: Equatable, Sendable {
    /// Shown in capitals by the view; stored as written ("Bought").
    let label: String
    let value: String
    /// Plain words (ordinary spaces): VoiceOver and the text contract.
    let subLine: String
    /// The sub line as drawn: a money pair is joined with non-breaking spaces (DSH1b-S2).
    let displaySubLine: String
    let metric: MetricColor
    let tone: StatTone
    /// Only a normal cell has a strong tint; warn and alert keep their own fills.
    let strength: StatStrength

    /// `subLine` may hold non-breaking spaces; the plain field has ordinary spaces.
    init(
        label: String, value: String, subLine: String, metric: MetricColor, tone: StatTone,
        strength: StatStrength = .standard
    ) {
        self.strength = strength
        self.label = label
        self.value = value
        self.subLine = NonBreakingText.spoken(subLine)
        self.displaySubLine = subLine
        self.metric = metric
        self.tone = tone
    }

    private var isStrong: Bool { strength == .strong && tone == .normal }

    /// The cell fill for the tone and strength.
    var fillPair: ThemeColorPair {
        isStrong ? metric.strongTintPair : tone.fillPair(metric: metric)
    }

    /// The number color for the tone and strength.
    var numberPair: ThemeColorPair {
        isStrong ? metric.strongNumberPair : tone.numberPair(metric: metric)
    }

    /// Icon that carries a non-normal tone.
    var toneIcon: String? { tone.icon }

    /// Words that carry a non-normal tone.
    var toneWord: String? { tone.word }

    /// One element for VoiceOver: label, value, sub line, then the tone words when there are any.
    var accessibilityLabel: String {
        var parts = [label, value, subLine]
        if let toneWord { parts.append(toneWord) }
        return parts.joined(separator: ", ")
    }

    /// A cell whose value is a money amount, formatted with the shared currency formatter.
    static func amount(
        label: String,
        amount: Decimal,
        currencyCode: String,
        locale: Locale,
        subLine: String,
        metric: MetricColor,
        tone: StatTone
    ) -> StatCellState {
        StatCellState(
            label: label,
            value: MoneyText.currency(amount, code: currencyCode, locale: locale),
            subLine: subLine,
            metric: metric,
            tone: tone
        )
    }
}
