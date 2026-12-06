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
    /// POLISH5 (F3): the banner above the card. The card itself carries no instruction.
    static let bannerText = LoadFailurePolicy.itemsUnavailableText

    /// With no cached items the stale-data banner ("Couldn't update. Showing saved data.") would contradict the
    /// card, so it reads the items text; every other banner message is kept.
    static func bannerMessage(_ message: String, availability: ListDetailItemsAvailability) -> String {
        availability == .unavailable && message == LoadFailurePolicy.staleDataText ? bannerText : message
    }

    static func make(itemsLoadFailed: Bool, hasItems: Bool) -> ListDetailItemsAvailability {
        itemsLoadFailed && !hasItems ? .unavailable : .available
    }
}
