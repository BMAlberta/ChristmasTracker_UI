//
//  ItemImageStatusState.swift
//  ChristmasTracker
//
//  FRM1-1 (spec 04 section 7.3): the state of the one image status row under an item's link field. Looking, Found
//  (from a page, naming its host only, or from the typed image link) and None. No picture is never an error.
//  The state holds the host only, never the link, so nothing built from it can show or log the full link.
//

import Foundation

nonisolated enum ItemImageStatusState: Equatable, Sendable {

    enum FoundSource: Equatable, Sendable {
        /// A picture found on the linked page. `host` is the link's host only; nil when the link has none.
        case page(host: String?)
        /// The person typed an image link and it is used.
        case typedImageLink
    }

    enum NoPicture: Equatable, Sendable {
        /// A lookup ran and found nothing.
        case lookupFoundNothing
        /// No link yet.
        case noLink
    }

    case looking
    case found(FoundSource)
    case none(NoPicture)

    static let imageStatusIdentifier = "item.imageStatus"

    var title: String {
        switch self {
        case .looking: "Looking for a picture…"
        case .found: "Found a picture"
        case .none: "No picture"
        }
    }

    var detail: String? {
        switch self {
        case .looking:
            "You can keep going while we look."
        case .found(.page(let host?)):
            "From \(host)."
        case .found(.page(nil)):
            nil
        case .found(.typedImageLink):
            "Using your image link."
        case .none(.lookupFoundNothing):
            "We couldn't find one on that page. The item still saves."
        case .none(.noLink):
            "Add a link and we'll look for one."
        }
    }

    /// One VoiceOver phrase for the row, also the live-region announcement when the state changes.
    var accessibilityLabel: String {
        guard let detail else { return title }
        return "\(title) \(detail)"
    }

    /// The state after a lookup found a picture on `link`: the host of the link only.
    static func foundOnPage(link: String) -> ItemImageStatusState {
        .found(.page(host: host(fromLink: link)))
    }

    /// The host of an http or https link, lower-cased, with no port, path, query or user info; nil for anything else.
    static func host(fromLink link: String) -> String? {
        let trimmed = link.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let components = URLComponents(string: trimmed),
              let scheme = components.scheme?.lowercased(), scheme == "http" || scheme == "https",
              var host = components.host?.lowercased() else { return nil }
        while host.hasSuffix(".") { host.removeLast() }
        return host.isEmpty ? nil : host
    }
}
