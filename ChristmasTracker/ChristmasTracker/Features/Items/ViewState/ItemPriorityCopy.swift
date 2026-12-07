//
//  ItemPriorityCopy.swift
//  ChristmasTracker
//
//  Pure copy for item priority on the Add, Edit and detail screens. 1 is the highest priority;
//  the word comes from `ListItemPriority`, the single source of the bands.
//

import Foundation

nonisolated enum ItemPriorityCopy {
    /// "Medium (5)", used by Item detail.
    static func detailText(_ priority: Int) -> String {
        "\(ListItemPriority(apiValue: priority).word) (\(priority))"
    }
}
