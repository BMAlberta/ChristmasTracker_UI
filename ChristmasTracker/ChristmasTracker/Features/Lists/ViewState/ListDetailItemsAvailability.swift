//
//  ListDetailItemsAvailability.swift
//  ChristmasTracker
//
//  LST1-6c fix round (F1): whether the items of a list detail can be drawn. A failed items load with nothing
//  cached is "unavailable": the screen then shows the header title and meta and an unavailable card, never the
//  empty card, the zero-item sentence or the stat cells. Cached items stay visible after a failed refresh.
//

import Foundation

nonisolated enum ListDetailItemsAvailability: Equatable, Sendable {
    case available
    case unavailable

    static let title = "Items unavailable"
    static let message = "Pull down to try again."

    static func make(itemsLoadFailed: Bool, hasItems: Bool) -> ListDetailItemsAvailability {
        itemsLoadFailed && !hasItems ? .unavailable : .available
    }
}
