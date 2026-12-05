//
//  QuickBudgetConfirmHintTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-5 (B2), criterion 5 (strings): the accessibility hint of "Record anyway" (buy.warn.confirm).
//  QuickBudgetCheckCopy.confirmHint(overBy:recipientName:) gives "This puts you $X over budget for NAME." and
//  QuickBudgetCheckCopy.confirmHint(overTotalBy:) gives "This puts you $X over your total budget." The money is
//  the same two-place text as the rest of the sheet; the plain form goes through NonBreakingText.spoken.
//
//  Covers QuickBudgetCheckCopy.confirmHint.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Quick budget confirm hint Tests")
struct QuickBudgetConfirmHintTests {

    private func dec(_ text: String) -> Decimal { ItemFixtures.decimal(text) }

    private func recipientHint(_ over: String, _ name: String) -> String {
        NonBreakingText.spoken(QuickBudgetCheckCopy.confirmHint(overBy: dec(over), recipientName: name))
    }

    private func totalHint(_ over: String) -> String {
        NonBreakingText.spoken(QuickBudgetCheckCopy.confirmHint(overTotalBy: dec(over)))
    }

    @Test("the recipient hint names the overage and the recipient")
    func recipientHintWords() {
        #expect(recipientHint("42.75", "Mia") == "This puts you $42.75 over budget for Mia.")
    }

    @Test("the total hint names the overage and the total budget")
    func totalHintWords() {
        #expect(totalHint("40") == "This puts you $40.00 over your total budget.")
    }

    @Test("money has two decimals and groups thousands",
          arguments: [("5", "$5.00"), ("0.5", "$0.50"), ("1234.5", "$1,234.50"), ("29.75", "$29.75")])
    func moneyFormat(over: String, text: String) {
        #expect(recipientHint(over, "Mia") == "This puts you \(text) over budget for Mia.")
        #expect(totalHint(over) == "This puts you \(text) over your total budget.")
    }

    @Test("money rounds to two places")
    func rounding() {
        #expect(recipientHint("42.754", "Mia") == "This puts you $42.75 over budget for Mia.")
        #expect(totalHint("42.756") == "This puts you $42.76 over your total budget.")
    }

    @Test("a name with an apostrophe is kept as typed")
    func apostropheName() {
        #expect(recipientHint("10", "Mia O'Brien") == "This puts you $10.00 over budget for Mia O'Brien.")
    }

    @Test("the hint carries no token or email marker")
    func hygiene() {
        for text in [recipientHint("10", "Mia"), totalHint("10")] {
            #expect(!text.lowercased().contains("token"))
            #expect(!text.contains("@"))
        }
    }

    @Test("the hint says the same thing as the budget block headline, plus the final full stop")
    func matchesTheHeadline() throws {
        let warning = BudgetWarning(
            level: .recipient, recipientName: "Mia", budgetLimit: dec("300"), currentSpent: dec("300"),
            purchaseAmount: dec("42.75"), overage: dec("42.75")
        )
        let copy = QuickBudgetCheckCopy(
            warnings: [warning], recipientName: "Mia", currencyCode: "USD", locale: Locale(identifier: "en_US")
        )
        let block = try #require(copy.blocks.first)
        #expect(recipientHint("42.75", "Mia") == NonBreakingText.spoken(block.headline) + ".")
    }
}
