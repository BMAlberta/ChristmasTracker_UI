//
//  RecordPurchaseQuickCopyTests.swift
//  ChristmasTrackerTests
//
//  LST1-8 part 1: the pure words of the record-purchase quick sheet. Written against the Gate 1
//  interface only. Display strings may carry non-breaking spaces, so the exact-text checks go
//  through `NonBreakingText.spoken` (the plain form).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("RecordPurchaseQuickCopy")
struct RecordPurchaseQuickCopyTests {

    private let us = Locale(identifier: "en_US")

    private func makeItem(
        price: Decimal? = nil,
        quantity: Int = 3,
        purchased: Int? = nil,
        remaining: Int? = nil
    ) -> ListItem {
        ItemFixtures.item(
            price: price,
            quantity: quantity,
            quantityPurchased: purchased,
            quantityRemaining: remaining
        )
    }

    private func summary(_ item: ListItem, code: String = "USD", locale: Locale? = nil) -> String {
        NonBreakingText.spoken(
            RecordPurchaseQuickCopy.itemSummary(item: item, currencyCode: code, locale: locale ?? us)
        )
    }

    private func note(_ quantity: Int, _ item: ListItem) -> String? {
        RecordPurchaseQuickCopy.overPurchaseNote(quantity: quantity, item: item).map(NonBreakingText.spoken)
    }

    // MARK: - Fixed strings

    @Test("fixed strings")
    func fixedStrings() {
        #expect(RecordPurchaseQuickCopy.title == "Record purchase")
        #expect(RecordPurchaseQuickCopy.moreDisclosure == "Store, order number and notes")
        #expect(RecordPurchaseQuickCopy.toastMessage == "Purchase recorded")
    }

    @Test("primary title follows canRecord")
    func primaryTitle() {
        #expect(RecordPurchaseQuickCopy.primaryTitle(canRecord: false) == "Enter the total cost")
        #expect(RecordPurchaseQuickCopy.primaryTitle(canRecord: true) == "Record purchase")
    }

    // MARK: - Item summary

    @Test("summary with a price shows the expected price with two decimals")
    func summaryWithPrice() {
        #expect(summary(makeItem(price: ItemFixtures.decimal("45"))) == "Expected $45.00")
        #expect(summary(makeItem(price: ItemFixtures.decimal("19.5"))) == "Expected $19.50")
    }

    @Test("summary with a price rounds to two places")
    func summaryRounds() {
        #expect(summary(makeItem(price: ItemFixtures.decimal("45.004"))) == "Expected $45.00")
        #expect(summary(makeItem(price: ItemFixtures.decimal("45.006"))) == "Expected $45.01")
    }

    @Test("summary without a price shows wanted and the open count")
    func summaryWithoutPrice() {
        #expect(summary(makeItem(quantity: 3, purchased: 1)) == "Wanted 3 · 2 still open")
        #expect(summary(makeItem(quantity: 3, remaining: 2)) == "Wanted 3 · 2 still open")
    }

    @Test("summary without a price uses the singular for one open")
    func summarySingular() {
        #expect(summary(makeItem(quantity: 1)) == "Wanted 1 · 1 still open")
        #expect(summary(makeItem(quantity: 3, remaining: 1)) == "Wanted 3 · 1 still open")
    }

    @Test("summary honours the currency code and locale")
    func summaryCurrencyAndLocale() {
        let item = makeItem(price: ItemFixtures.decimal("45"))
        #expect(summary(item, code: "GBP", locale: Locale(identifier: "en_GB")) == "Expected £45.00")
        let german = Locale(identifier: "de_DE")
        let expected = "Expected " + NonBreakingText.spoken(MoneyText.currency(ItemFixtures.decimal("45"), code: "EUR", locale: german))
        #expect(summary(item, code: "EUR", locale: german) == expected)
        #expect(summary(item, code: "EUR", locale: german).contains("45,00"))
    }

    // MARK: - Open count

    @Test("open count prefers quantityRemaining")
    func openCountRemaining() {
        #expect(RecordPurchaseQuickCopy.openCount(item: makeItem(quantity: 5, purchased: 1, remaining: 2)) == 2)
    }

    @Test("open count falls back to requested minus purchased")
    func openCountFallback() {
        #expect(RecordPurchaseQuickCopy.openCount(item: makeItem(quantity: 5, purchased: 2)) == 3)
    }

    @Test("open count with no counts is the requested quantity")
    func openCountNilCounts() {
        #expect(RecordPurchaseQuickCopy.openCount(item: makeItem(quantity: 4)) == 4)
    }

    @Test("open count is never below zero")
    func openCountFloor() {
        #expect(RecordPurchaseQuickCopy.openCount(item: makeItem(quantity: 2, purchased: 5)) == 0)
        #expect(RecordPurchaseQuickCopy.openCount(item: makeItem(quantity: 2, purchased: 2)) == 0)
        #expect(RecordPurchaseQuickCopy.openCount(item: makeItem(quantity: 2, remaining: -1)) == 0)
    }

    // MARK: - Over-purchase note

    @Test("note is present only above the open count")
    func noteOnlyAbove() {
        let item = makeItem(quantity: 3, purchased: 1)
        #expect(note(3, item) == "That's more than the 2 still open. You can still record it.")
        #expect(note(2, item) == nil)
        #expect(note(1, item) == nil)
    }

    @Test("note uses the singular for one open")
    func noteSingular() {
        let item = makeItem(quantity: 3, remaining: 1)
        #expect(note(2, item) == "That's more than the 1 still open. You can still record it.")
    }

    @Test("note is nil at equal and below, and for a nil-count item within its requested quantity")
    func noteNilCases() {
        #expect(note(4, makeItem(quantity: 4)) == nil)
        #expect(note(1, makeItem(quantity: 4)) == nil)
        #expect(note(5, makeItem(quantity: 4)) != nil)
    }

    /// Pinned decision: when nothing is open the rule `quantity > openCount` still holds for any
    /// quantity of 1 or more, so the note exists, but it must never print a zero count.
    @Test("note with nothing open exists and never prints a zero or negative count")
    func noteWhenNothingOpen() throws {
        for item in [makeItem(quantity: 2, purchased: 2), makeItem(quantity: 2, purchased: 5), makeItem(quantity: 2, remaining: 0)] {
            for quantity in [1, 2, 7] {
                let text = try #require(note(quantity, item), "quantity \(quantity) with nothing open still gets a note")
                #expect(!text.contains("0 still open"))
                #expect(!text.contains("-1"))
                #expect(!text.contains("more than the 0"))
                #expect(!text.contains("-"))
                #expect(text.contains("You can still record it."))
            }
        }
    }

    @Test("note never contains a token or an email marker")
    func noteHygiene() throws {
        let text = try #require(note(9, makeItem(quantity: 3, remaining: 2)))
        #expect(!text.lowercased().contains("token"))
        #expect(!text.contains("@"))
    }

    // MARK: - Source scan

    @Test("the new production file never uses myRole, Double, Float or a force unwrap")
    func sourceScan() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath), "Could not find the app source folder")
        let paths = [
            "Features/Purchases/ViewState/RecordPurchaseQuickCopy.swift",
            "Features/Purchases/ViewState/QuickBudgetCheckCopy.swift"
        ]
        #expect(tree.exists(paths[0]), "RecordPurchaseQuickCopy.swift must exist")
        for path in paths where tree.exists(path) {
            let source = try #require(PurchaseScreenScan.load(path, tree: tree))
            let bare = source.bare
            #expect(!bare.contains("myRole"), "\(path): myRole")
            #expect(bare.range(of: #"\bDouble\b"#, options: .regularExpression) == nil, "\(path): Double")
            #expect(bare.range(of: #"\bFloat\b"#, options: .regularExpression) == nil, "\(path): Float")
            #expect(bare.range(of: #"[A-Za-z0-9_\)\]]!(?![=])"#, options: .regularExpression) == nil, "\(path): force unwrap")
        }
    }
}
