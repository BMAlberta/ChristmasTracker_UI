//
//  TotalCostIssueTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-5 (B3), criterion 2: RecordPurchaseFormState.totalCostIssue(for:locale:) is nil when parseTotalCost
//  succeeds, .tooLarge for a readable positive number above 999,999.99, and .unreadable for everything else
//  (empty, letters, more than two decimals, zero or negative).
//
//  Covers RecordPurchaseFormState.totalCostIssue and TotalCostIssue.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Total cost issue Tests")
struct TotalCostIssueTests {

    private let enUS = Locale(identifier: "en_US")
    private let deDE = Locale(identifier: "de_DE")

    private func issue(_ text: String, _ locale: Locale? = nil) -> TotalCostIssue? {
        RecordPurchaseFormState.totalCostIssue(for: text, locale: locale ?? enUS)
    }

    @Test("A valid amount has no issue",
          arguments: ["24.99", "1,234.50", "0.01", "999999.99", "12", "  12.50  ", ".50", "12."])
    func validIsNil(text: String) {
        #expect(issue(text) == nil, "\(text)")
        #expect(RecordPurchaseFormState.parseTotalCost(text, locale: enUS) != nil, "\(text)")
    }

    @Test("Empty, letters, extra decimals, zero and negatives are unreadable",
          arguments: ["", "   ", "abc", "12.345", "0", "0.00", "-5", "-5.00", "1.2.3", "$", ".", "12abc", "1e2"])
    func unreadable(text: String) {
        #expect(issue(text) == .unreadable, "\(text)")
    }

    @Test("A readable amount above the maximum is too large",
          arguments: ["1000000", "1000000.00", "1,000,000", "1,000,000.50", "5000000", "99999999.99", "1000000."])
    func tooLarge(text: String) {
        #expect(issue(text) == .tooLarge, "\(text)")
    }

    @Test("The edge: 999999.99 is valid and 1000000 is too large")
    func edge() {
        #expect(issue("999999.99") == nil)
        #expect(issue("1000000") == .tooLarge)
        #expect(issue("1000000.01") == .tooLarge)
    }

    @Test("A too large amount with more than two decimals is not readable as an amount")
    func tooLargeWithThreeDecimalsIsUnreadable() {
        #expect(issue("1000000.001") == .unreadable)
    }

    @Test("The issue follows the locale")
    func localeAware() {
        #expect(issue("1.234,50", deDE) == nil)
        #expect(issue("12,50", deDE) == nil)
        #expect(issue("1.000.000,00", deDE) == .tooLarge)
        #expect(issue("abc", deDE) == .unreadable)
        #expect(issue("", deDE) == .unreadable)
    }

    @Test("The issue is nil exactly when parseTotalCost succeeds",
          arguments: ["", "abc", "0", "12.5", "12.345", "999999.99", "1000000", "-1", "1,234.50"])
    func agreesWithParser(text: String) {
        let parsed = RecordPurchaseFormState.parseTotalCost(text, locale: enUS)
        #expect((issue(text) == nil) == (parsed != nil), "\(text)")
    }
}
