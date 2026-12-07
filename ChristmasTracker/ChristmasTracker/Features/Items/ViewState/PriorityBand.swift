//
//  PriorityBand.swift
//  ChristmasTracker
//
//  FRM1-5 (spec 04 section 5.4): the three priority words of the item form. The code stores 1 to 10; the bands are
//  1 to 3 High, 4 to 6 Medium, 7 to 10 Low (the same edges as `ListItemPriority`). Choosing a word sets its
//  representative number (High 2, Medium 5, Low 8). The line under the control shows the word with its number.
//

import Foundation

nonisolated enum PriorityBand: CaseIterable, Equatable, Sendable {
    case high
    case medium
    case low

    /// The note under the line, naming the three bands.
    static let note = "High is 1 to 3, Medium 4 to 6, Low 7 to 10."

    /// The band of a stored number. A number outside 1 to 10 clamps to the nearest band.
    static func band(for priority: Int) -> PriorityBand {
        if priority <= PriorityBand.high.range.upperBound { return .high }
        if priority <= PriorityBand.medium.range.upperBound { return .medium }
        return .low
    }

    /// "Low (8)", the line under the control.
    static func lineText(for priority: Int) -> String {
        band(for: priority).title + " (" + String(priority) + ")"
    }

    /// "Medium priority, 4", what VoiceOver speaks.
    static func accessibilityValue(for priority: Int) -> String {
        band(for: priority).title + " priority, " + String(priority)
    }

    /// The segment label.
    var title: String {
        switch self {
        case .high: "High"
        case .medium: "Medium"
        case .low: "Low"
        }
    }

    /// The number a choice of this word sets.
    var representativeNumber: Int {
        switch self {
        case .high: 2
        case .medium: 5
        case .low: 8
        }
    }

    var range: ClosedRange<Int> {
        switch self {
        case .high: 1...3
        case .medium: 4...6
        case .low: 7...10
        }
    }
}
