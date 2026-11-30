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
    let subLine: String
    let metric: MetricColor
    let tone: StatTone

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
