//
//  ItemPriorityCopy.swift
//  ChristmasTracker
//
//  Pure copy for item priority on the Add, Edit and detail screens. 1 is the highest priority;
//  the word comes from `ListItemPriority`, the single source of the bands.
//

import Foundation

nonisolated enum ItemPriorityCopy {
    static let helpText =
        "1 is the highest priority and 10 the lowest. 1 to 3 is High, 4 to 6 Medium, 7 to 10 Low."

    /// "Medium (5)", used by Item detail.
    static func detailText(_ priority: Int) -> String {
        "\(ListItemPriority(apiValue: priority).word) (\(priority))"
    }

    /// "Priority: 5 (Medium)", the stepper label.
    static func stepperLabel(_ priority: Int) -> String {
        "Priority: \(priority) (\(ListItemPriority(apiValue: priority).word))"
    }

    /// "5, Medium priority", the spoken stepper value.
    static func accessibilityValue(_ priority: Int) -> String {
        "\(priority), \(ListItemPriority(apiValue: priority).word) priority"
    }
}
