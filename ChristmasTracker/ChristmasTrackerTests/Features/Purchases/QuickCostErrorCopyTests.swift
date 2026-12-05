//
//  QuickCostErrorCopyTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-5 (B3), criterion 3: RecordPurchaseQuickCopy.costErrorText(for:) words each TotalCostIssue exactly,
//  and the primary title rule is unchanged.
//
//  Covers RecordPurchaseQuickCopy.costErrorText and RecordPurchaseQuickCopy.primaryTitle.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Quick sheet cost error copy Tests")
struct QuickCostErrorCopyTests {

    @Test("unreadable reads: Enter an amount like 24.99")
    func unreadableWords() {
        #expect(RecordPurchaseQuickCopy.costErrorText(for: .unreadable) == "Enter an amount like 24.99")
    }

    @Test("too large reads: Enter an amount under $1,000,000")
    func tooLargeWords() {
        #expect(RecordPurchaseQuickCopy.costErrorText(for: .tooLarge) == "Enter an amount under $1,000,000")
    }

    @Test("the two words differ and carry no token or email marker")
    func hygiene() {
        let texts = [TotalCostIssue.unreadable, .tooLarge].map { RecordPurchaseQuickCopy.costErrorText(for: $0) }
        #expect(Set(texts).count == 2)
        for text in texts {
            #expect(!text.lowercased().contains("token"))
            #expect(!text.contains("@"))
        }
    }

    @Test("the primary title is unchanged: cost words until valid, then Record purchase")
    func primaryTitleRule() {
        #expect(RecordPurchaseQuickCopy.primaryTitle(canRecord: false) == "Enter the total cost")
        #expect(RecordPurchaseQuickCopy.primaryTitle(canRecord: true) == "Record purchase")
    }
}
