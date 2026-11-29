//
//  AccessibilityIDScanRuleTests.swift
//  ChristmasTrackerTests
//
//  UT1b (criterion E): the shared identifier scan rule accepts the helper form
//  `AccessibilityID.make("literal.base", id: <expression>)` and still rejects interpolation and
//  concatenation, including identifiers built from display text.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Accessibility identifier scan rule Tests")
struct AccessibilityIDScanRuleTests {

    private static func matches(_ pattern: String, in text: String) throws -> Bool {
        !(try ItemSourceScan.matchingLines(pattern, in: text)).isEmpty
    }

    nonisolated static let allowed: [String] = [
        #".accessibilityIdentifier("dashboard.listRow")"#,
        #".accessibilityIdentifier(AccessibilityID.make("dashboard.listRow", id: list.id))"#,
        #".accessibilityIdentifier(AccessibilityID.make("dashboard.listRow", id: row.state.id))"#,
        #".accessibilityIdentifier( AccessibilityID.make( "list.row" , id: id ))"#
    ]

    nonisolated static let rejectedInterpolation: [String] = [
        #".accessibilityIdentifier("row-\(list.id)")"#,
        #".accessibilityIdentifier("\(list.name)")"#,
        #".accessibilityIdentifier(AccessibilityID.make("row-\(list.name)", id: list.id))"#
    ]

    nonisolated static let rejectedConcatenation: [String] = [
        #".accessibilityIdentifier("row-" + list.id)"#,
        #".accessibilityIdentifier(prefix + list.name)"#,
        #".accessibilityIdentifier(AccessibilityID.make("row." + list.name, id: list.id))"#
    ]

    nonisolated static let rejected: [String] = rejectedInterpolation + rejectedConcatenation

    @Test("the pattern set accepts the helper form and plain literals", arguments: allowed)
    func patternsAccept(source: String) throws {
        #expect(try !Self.matches(AccessibilityIDScanPatterns.interpolation, in: source), "\(source)")
        #expect(try !Self.matches(AccessibilityIDScanPatterns.concatenation, in: source), "\(source)")
    }

    @Test("the pattern set rejects interpolation", arguments: rejectedInterpolation)
    func patternsRejectInterpolation(source: String) throws {
        #expect(try Self.matches(AccessibilityIDScanPatterns.interpolation, in: source), "\(source)")
    }

    @Test("the pattern set rejects concatenation", arguments: rejectedConcatenation)
    func patternsRejectConcatenation(source: String) throws {
        #expect(try Self.matches(AccessibilityIDScanPatterns.concatenation, in: source), "\(source)")
    }

    @Test("the purchase view rule accepts the helper form", arguments: allowed)
    func recordRuleAccepts(source: String) {
        #expect(RecordPurchaseViewRules.logAndIdentifierViolations(inCode: source).isEmpty, "\(source)")
    }

    @Test("the purchase view rule rejects interpolation and concatenation",
          arguments: rejected)
    func recordRuleRejects(source: String) {
        #expect(!RecordPurchaseViewRules.logAndIdentifierViolations(inCode: source).isEmpty, "\(source)")
    }

    @Test("the budget view rule accepts the helper form", arguments: allowed)
    func budgetRuleAccepts(source: String) {
        #expect(BudgetViewRules.identifierInterpolationViolations(inCode: source).isEmpty, "\(source)")
    }

    @Test("the budget view rule rejects interpolation and concatenation",
          arguments: rejected)
    func budgetRuleRejects(source: String) {
        #expect(!BudgetViewRules.identifierInterpolationViolations(inCode: source).isEmpty, "\(source)")
    }

    @Test("the literal-or-helper call pattern accepts a literal and the helper form only")
    func literalOrHelperCall() throws {
        for source in Self.allowed {
            #expect(try Self.matches(AccessibilityIDScanPatterns.literalOrHelperCall, in: source), "\(source)")
        }
        for source in Self.rejectedInterpolation + Self.rejectedConcatenation {
            #expect(try !Self.matches(AccessibilityIDScanPatterns.literalOrHelperCall, in: source), "\(source)")
        }
    }
}
