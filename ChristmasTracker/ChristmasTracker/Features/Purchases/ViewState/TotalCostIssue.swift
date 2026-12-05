//
//  TotalCostIssue.swift
//  ChristmasTracker
//
//  POLISH1-5 (B3): why a typed total cost is not valid. The quick record-purchase sheet shows it as an inline
//  error once the field lost focus or the disabled button was tapped (spec 02 section 15, item 3).
//

import Foundation

nonisolated enum TotalCostIssue: Equatable, Sendable {
    /// Empty, letters, more than two decimals, zero or negative.
    case unreadable
    /// A readable positive amount above 999,999.99.
    case tooLarge
}
