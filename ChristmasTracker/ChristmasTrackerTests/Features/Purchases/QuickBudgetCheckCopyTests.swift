//
//  QuickBudgetCheckCopyTests.swift
//  ChristmasTrackerTests
//
//  LST1-8 part 1: the pure words of the quick sheet's "Check your budget" step. Written against
//  the Gate 1 interface only. Display strings may carry non-breaking spaces (money pairs); the
//  plain form is `NonBreakingText.spoken`.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("QuickBudgetCheckCopy")
struct QuickBudgetCheckCopyTests {

    private let us = Locale(identifier: "en_US")

    private func dec(_ text: String) -> Decimal { ItemFixtures.decimal(text) }

    private func recipientWarning(
        name: String? = "Mia",
        limit: String = "300",
        spent: String = "300",
        amount: String = "42.75",
        over: String = "42.75"
    ) -> BudgetWarning {
        BudgetWarning(
            level: .recipient,
            recipientName: name,
            budgetLimit: dec(limit),
            currentSpent: dec(spent),
            purchaseAmount: dec(amount),
            overage: dec(over)
        )
    }

    private func totalWarning(limit: String = "1000", spent: String = "980", amount: String = "60", over: String = "40") -> BudgetWarning {
        BudgetWarning(
            level: .total,
            recipientName: nil,
            budgetLimit: dec(limit),
            currentSpent: dec(spent),
            purchaseAmount: dec(amount),
            overage: dec(over)
        )
    }

    private func makeSUT(
        _ warnings: [BudgetWarning],
        recipient: String = "Mia",
        code: String = "USD",
        locale: Locale? = nil
    ) -> QuickBudgetCheckCopy {
        QuickBudgetCheckCopy(warnings: warnings, recipientName: recipient, currencyCode: code, locale: locale ?? us)
    }

    private func plain(_ text: String) -> String { NonBreakingText.spoken(text) }

    // MARK: - Fixed titles

    @Test("empty warnings give no blocks and still the fixed titles")
    func emptyWarnings() {
        let sut = makeSUT([])
        #expect(sut.blocks.isEmpty)
        #expect(sut.title == "Check your budget")
        #expect(sut.confirmTitle == "Record anyway")
        #expect(sut.changeTitle == "Change the amount")
    }

    @Test("the titles are the same with warnings")
    func titlesWithWarnings() {
        let sut = makeSUT([recipientWarning()])
        #expect(sut.title == "Check your budget")
        #expect(sut.confirmTitle == "Record anyway")
        #expect(sut.changeTitle == "Change the amount")
    }

    // MARK: - Recipient level

    @Test("a recipient warning words the headline and the detail from the warning's own numbers")
    func recipientBlock() throws {
        let sut = makeSUT([recipientWarning()])
        let block = try #require(sut.blocks.first)
        #expect(sut.blocks.count == 1)
        #expect(plain(block.headline) == "This puts you $42.75 over budget for Mia")
        #expect(plain(block.detail) == "The limit is $300.00. You've spent $300.00 so far and this purchase is $42.75.")
    }

    @Test("the detail uses the warning's limit, spent and purchase amount, not the overage")
    func detailUsesOwnNumbers() throws {
        let sut = makeSUT([recipientWarning(limit: "120.5", spent: "100", amount: "50.25", over: "29.75")])
        let block = try #require(sut.blocks.first)
        #expect(plain(block.headline) == "This puts you $29.75 over budget for Mia")
        #expect(plain(block.detail) == "The limit is $120.50. You've spent $100.00 so far and this purchase is $50.25.")
    }

    @Test("the recipient name comes from the warning when it has one")
    func recipientNameFromWarning() throws {
        let sut = makeSUT([recipientWarning(name: "Noah")], recipient: "Someone Else")
        let block = try #require(sut.blocks.first)
        #expect(plain(block.headline).hasSuffix("for Noah"))
    }

    @Test("a recipient warning without a name falls back to the sheet's recipient name")
    func recipientNameFallback() throws {
        let sut = makeSUT([recipientWarning(name: nil)], recipient: "Mia")
        let block = try #require(sut.blocks.first)
        #expect(plain(block.headline) == "This puts you $42.75 over budget for Mia")
    }

    @Test("apostrophes in a recipient name are kept as typed")
    func apostropheNames() throws {
        let straight = try #require(makeSUT([recipientWarning(name: "Mia O'Brien")]).blocks.first)
        #expect(plain(straight.headline) == "This puts you $42.75 over budget for Mia O'Brien")
        let curly = try #require(makeSUT([recipientWarning(name: "Mia O\u{2019}Brien")]).blocks.first)
        #expect(plain(curly.headline) == "This puts you $42.75 over budget for Mia O\u{2019}Brien")
    }

    // MARK: - Total level

    @Test("a total warning words the headline as the total budget")
    func totalBlock() throws {
        let sut = makeSUT([totalWarning()])
        let block = try #require(sut.blocks.first)
        #expect(sut.blocks.count == 1)
        #expect(plain(block.headline) == "This puts you $40.00 over your total budget")
        #expect(plain(block.detail) == "The limit is $1,000.00. You've spent $980.00 so far and this purchase is $60.00.")
        #expect(!plain(block.headline).contains("Mia"))
    }

    // MARK: - Order

    @Test("both warnings come recipient first, then total, one block each")
    func bothInOrder() {
        let sut = makeSUT([recipientWarning(), totalWarning()])
        #expect(sut.blocks.count == 2)
        #expect(plain(sut.blocks[0].headline) == "This puts you $42.75 over budget for Mia")
        #expect(plain(sut.blocks[1].headline) == "This puts you $40.00 over your total budget")
    }

    @Test("the blocks keep the warnings' order")
    func keepsGivenOrder() {
        let sut = makeSUT([totalWarning(), recipientWarning()])
        #expect(sut.blocks.count == 2)
        #expect(plain(sut.blocks[0].headline).hasSuffix("over your total budget"))
        #expect(plain(sut.blocks[1].headline).hasSuffix("for Mia"))
    }

    // MARK: - Money, spaces, locales

    @Test("display strings use non-breaking spaces and the plain form uses ordinary spaces")
    func nonBreakingSpaces() throws {
        let block = try #require(makeSUT([recipientWarning()]).blocks.first)
        for text in [block.headline, block.detail] {
            #expect(text.contains("\u{00A0}"), "display text keeps money pairs together: \(text)")
            let spoken = NonBreakingText.spoken(text)
            #expect(!spoken.contains("\u{00A0}"))
            #expect(!spoken.contains("\u{202F}"))
            #expect(spoken.contains(" "))
        }
    }

    @Test("money rounds to two decimal places")
    func rounding() throws {
        let block = try #require(makeSUT([recipientWarning(limit: "300", spent: "299.994", amount: "42.756", over: "42.754")]).blocks.first)
        #expect(plain(block.headline) == "This puts you $42.75 over budget for Mia")
        #expect(plain(block.detail) == "The limit is $300.00. You've spent $299.99 so far and this purchase is $42.76.")
    }

    @Test("money honours the injected currency code and locale")
    func currencyAndLocale() throws {
        let gb = try #require(makeSUT([recipientWarning()], code: "GBP", locale: Locale(identifier: "en_GB")).blocks.first)
        #expect(plain(gb.headline) == "This puts you £42.75 over budget for Mia")
        #expect(plain(gb.detail) == "The limit is £300.00. You've spent £300.00 so far and this purchase is £42.75.")

        let german = Locale(identifier: "de_DE")
        let de = try #require(makeSUT([recipientWarning()], code: "EUR", locale: german).blocks.first)
        let overage = plain(MoneyText.currency(dec("42.75"), code: "EUR", locale: german))
        #expect(plain(de.headline) == "This puts you \(overage) over budget for Mia")
        #expect(plain(de.headline).contains("42,75"))
    }

    // MARK: - Hygiene and value semantics

    @Test("no string carries a token or an email marker")
    func noTokenOrEmail() {
        let sut = makeSUT([recipientWarning(), totalWarning()])
        var strings = [sut.title, sut.confirmTitle, sut.changeTitle]
        for block in sut.blocks { strings += [block.headline, block.detail] }
        for text in strings {
            #expect(!text.lowercased().contains("token"), "\(text)")
            #expect(!text.contains("@"), "\(text)")
        }
    }

    @Test("equal inputs give equal values")
    func equatable() {
        #expect(makeSUT([recipientWarning()]) == makeSUT([recipientWarning()]))
        #expect(makeSUT([recipientWarning()]) != makeSUT([totalWarning()]))
    }
}
