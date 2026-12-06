//
//  ListGroupHeaderState.swift
//  ChristmasTracker
//
//  LST1-5b: the pure state of an item group header (spec 02 section 5): the uppercase label with its count,
//  the icon and tint of the 24pt tile, the note under SURPRISES, and the identifier. The flat group of a
//  blind list (recipient or viewer) shows no count and no state wording.
//

import Foundation
import SwiftUI

nonisolated enum ListGroupTint: Equatable, Sendable {
    case person(PersonHue)
    case bought, surprise, neutral

    var iconPair: ThemeColorPair {
        switch self {
        case .person(let hue): return hue.pair
        case .bought: return MetricColor.bought.pair
        case .surprise: return MetricColor.surprise.pair
        case .neutral: return ThemeColorPair(token: .textMuted)
        }
    }

    /// The icon colour at 16% over the surface.
    var tilePair: ThemeColorPair { iconPair.overSurface(opacity: ThemeTint.person) }
}

nonisolated enum ListGroupHeaderLayout {
    /// At accessibility sizes the accessory stacks under the heading so the heading is not squeezed.
    static func stacksAccessory(dynamicTypeSize: DynamicTypeSize) -> Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    /// F2: at accessibility sizes the icon tile sits above the label, so a long word (SURPRISES) keeps the full
    /// width instead of breaking inside the word beside the tile.
    static func stacksTile(dynamicTypeSize: DynamicTypeSize) -> Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    /// F10: the icon tile follows the text size but never grows past `AppSize.groupTileMax` (44pt).
    @MainActor
    static func tileSide(scaled: CGFloat) -> CGFloat {
        min(scaled, AppSize.groupTileMax)
    }
}

nonisolated struct ListGroupHeaderState: Equatable, Sendable {
    let kind: ListDetailGroupKind
    let title: String
    /// Nil for the flat group: blind lists never show counts.
    let count: Int?
    let iconName: String
    let tint: ListGroupTint
    let note: String?

    /// The label and the note: muted text.
    static let wordPair = ThemeColorPair(token: .textMuted)

    init(kind: ListDetailGroupKind, count: Int, hue: PersonHue, recipientName: String, flatTitle: String) {
        self.kind = kind
        switch kind {
        case .open:
            title = "Still to buy"
            self.count = count
            iconName = AppIcons.cart
            tint = .person(hue)
            note = nil
        case .bought:
            title = "Bought"
            self.count = count
            iconName = AppIcons.check
            tint = .bought
            note = nil
        case .surprises:
            title = "Surprises"
            self.count = count
            iconName = AppIcons.surprise
            tint = .surprise
            note = "\(recipientName) can't see these."
        case .flat:
            title = flatTitle
            self.count = nil
            iconName = AppIcons.gift
            tint = .neutral
            note = nil
        }
    }

    /// The label as drawn: "STILL TO BUY · 3", with a non-breaking space before the dot so "· 3" stays attached
    /// to the word before it and a wrapped line never starts with the dot (F2).
    var displayText: String {
        guard let count else { return title.uppercased() }
        return NonBreakingText.joinedWithDots([title.uppercased(), "\(count)"])
    }

    /// The label as spoken: "Still to buy, 3", then the note.
    var accessibilityLabel: String {
        var label = count.map { "\(title), \($0)" } ?? title
        if let note { label += ". \(note)" }
        return label
    }

    /// The icon tile's own identifier (UI tests read its frame).
    var tileIdentifier: String { identifier + ".tile" }

    var identifier: String {
        switch kind {
        case .open: return "list.group.open"
        case .bought: return "list.group.bought"
        case .surprises: return "list.group.surprises"
        case .flat: return "list.group.items"
        }
    }
}
