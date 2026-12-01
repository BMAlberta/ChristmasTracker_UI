//
//  StatCellStateTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: the pure view state of the stat cell: one accessibility element reading label, value and
//  sub line; the tone is carried by words and an icon, never colour alone.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("StatCellState Tests")
struct StatCellStateTests {

    private func cell(
        label: String = "Bought",
        value: String = "5",
        sub: String = "gifts",
        metric: MetricColor = .bought,
        tone: StatTone = .normal
    ) -> StatCellState {
        StatCellState(label: label, value: value, subLine: sub, metric: metric, tone: tone)
    }

    @Test("A normal cell reads label, value and sub line as one phrase")
    func normalLabel() {
        #expect(cell().accessibilityLabel == "Bought, 5, gifts")
    }

    @Test("A normal cell has no tone icon and no tone word")
    func normalHasNoTone() {
        let state = cell()
        #expect(state.toneIcon == nil)
        #expect(state.toneWord == nil)
    }

    @Test("A warn cell adds the icon and the words Near limit")
    func warn() {
        let state = cell(label: "Budget left", value: "$90.00", sub: "of $1,000.00", metric: .budget, tone: .warn)
        #expect(state.toneIcon == AppIcons.warning)
        #expect(state.toneWord == "Near limit")
        #expect(state.accessibilityLabel == "Budget left, $90.00, of $1,000.00, Near limit")
    }

    @Test("An alert cell adds the icon and the words Over budget")
    func alert() {
        let state = cell(label: "Budget", value: "-$30.00", sub: "over $300.00", metric: .budget, tone: .alert)
        #expect(state.toneIcon == AppIcons.alert)
        #expect(state.toneWord == "Over budget")
        #expect(state.accessibilityLabel == "Budget, -$30.00, over $300.00, Over budget")
    }

    @Test("Every non-normal tone has both an icon and words, so colour is never the only signal")
    func toneIsNeverColourAlone() {
        for tone in StatTone.allCases where tone != .normal {
            let state = cell(tone: tone)
            #expect(state.toneIcon != nil, "\(tone) icon")
            #expect(state.toneWord?.isEmpty == false, "\(tone) words")
        }
    }

    @Test("The money factory formats a Decimal with the shared currency formatter")
    func moneyFactory() {
        let locale = Locale(identifier: "en_US")
        let state = StatCellState.amount(
            label: "Spent", amount: Decimal(string: "255.49") ?? 0, currencyCode: "USD", locale: locale,
            subLine: "this year", metric: .spent, tone: .normal
        )
        #expect(state.value == "$255.49")
        #expect(state.accessibilityLabel == "Spent, $255.49, this year")
    }

    @Test("A negative Decimal shows as -$X for the over-budget cell")
    func negativeMoney() {
        let state = StatCellState.amount(
            label: "Budget", amount: Decimal(string: "-30") ?? 0, currencyCode: "USD", locale: Locale(identifier: "en_US"),
            subLine: "over $300.00", metric: .budget, tone: .alert
        )
        #expect(state.value == "-$30.00")
    }

    @Test("The label is stored as written; the view shows it in capitals")
    func labelStoredAsWritten() {
        #expect(cell(label: "Bought").label == "Bought")
    }
}
