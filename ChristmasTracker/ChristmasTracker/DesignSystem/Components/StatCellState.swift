//
//  StatCellState.swift
//  ChristmasTracker
//
//  DSH-1: the pure view state of a stat cell. Plain values in, words out: the caller decides the
//  strings and the tone; this type decides what VoiceOver reads and which icon and words carry the
//  tone (never colour alone).
//

import Foundation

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

    /// `subLine` may hold non-breaking spaces; the plain field has ordinary spaces.
    init(label: String, value: String, subLine: String, metric: MetricColor, tone: StatTone) {
        self.label = label
        self.value = value
        self.subLine = NonBreakingText.spoken(subLine)
        self.displaySubLine = subLine
        self.metric = metric
        self.tone = tone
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
