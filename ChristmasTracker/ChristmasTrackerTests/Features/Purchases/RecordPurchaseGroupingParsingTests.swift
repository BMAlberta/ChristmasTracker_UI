//
//  RecordPurchaseGroupingParsingTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-5 (B3), criterion 1: RecordPurchaseFormState.parseTotalCost(_:locale:) accepts the locale's grouping
//  separator ("1,234.50" in en_US and "1.234,50" in de_DE are 1234.50). The maximum stays 999,999.99, at most two
//  decimals, positive, exact Decimal. Letters and a second decimal separator stay rejected.
//
//  Covers RecordPurchaseFormState.parseTotalCost.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Record purchase grouped cost parsing Tests")
struct RecordPurchaseGroupingParsingTests {

    private let enUS = Locale(identifier: "en_US")
    private let deDE = Locale(identifier: "de_DE")

    private func parse(_ text: String, _ locale: Locale) -> Decimal? {
        RecordPurchaseFormState.parseTotalCost(text, locale: locale)
    }

    @Test("en_US accepts the comma as grouping and parses the exact Decimal",
          arguments: [("1,234.50", "1234.50"), ("12,345.67", "12345.67"), ("999,999.99", "999999.99"),
                      ("1,234", "1234"), ("  1,234.50  ", "1234.50")])
    func enUSGrouping(text: String, expected: String) {
        #expect(parse(text, enUS) == PurchaseFixtures.decimal(expected), "\(text)")
    }

    @Test("de_DE accepts the dot as grouping and the comma as decimal",
          arguments: [("1.234,50", "1234.50"), ("12.345,67", "12345.67"), ("999.999,99", "999999.99"),
                      ("1.234", "1234"), ("  1.234,50  ", "1234.50")])
    func deDEGrouping(text: String, expected: String) {
        #expect(parse(text, deDE) == PurchaseFixtures.decimal(expected), "\(text)")
    }

    @Test("The boundaries hold: 999999.99 is valid, 1000000 is not, with and without grouping")
    func boundaries() {
        #expect(parse("999999.99", enUS) == PurchaseFixtures.decimal("999999.99"))
        #expect(parse("1000000", enUS) == nil)
        #expect(parse("1,000,000", enUS) == nil)
        #expect(parse("1,000,000.00", enUS) == nil)
        #expect(parse("999999,99", deDE) == PurchaseFixtures.decimal("999999.99"))
        #expect(parse("1.000.000,00", deDE) == nil)
    }

    @Test("The clear rejections still hold in en_US",
          arguments: ["abc", "12.345", "0", "-5", "", "1.2.3", "1,234.5.0", "1,234.567"])
    func enUSRejections(text: String) {
        #expect(parse(text, enUS) == nil, "\(text)")
    }

    @Test("The clear rejections still hold in de_DE",
          arguments: ["abc", "12,345", "0", "-5", "", "1,2,3", "1.234,5,0", "1.234,567"])
    func deDERejections(text: String) {
        #expect(parse(text, deDE) == nil, "\(text)")
    }

    @Test("The form state accepts a grouped amount and builds the draft with the exact Decimal")
    func formStateAcceptsGrouping() {
        let input = RecordPurchaseFormInput(
            quantity: 1, totalCostText: "1,234.50", storeName: "", notes: "", confirmationNumber: "", trackingNumber: ""
        )
        let state = RecordPurchaseFormState(input: input, quantityRemaining: nil, currencyCode: "USD", locale: enUS)
        #expect(state.totalCostInvalid == false)
        #expect(state.costAndQuantityAreValid)
        #expect(state.draft?.totalCost == PurchaseFixtures.decimal("1234.50"))
    }
}
