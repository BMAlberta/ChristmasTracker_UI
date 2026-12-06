//
//  ListDetailRowLayout.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 5: the pure layout decisions of an item row (Detailed and Compact) and of a
//  gallery card: what sits at the trailing edge (chevron, Buy button, nothing), where the pill goes, whether the
//  name is dimmed (only Already bought, never struck through), the Buy button's words, the meta text drawn beside
//  the priority bars, and the label VoiceOver reads (the content model's, untouched). Also the group rules: the
//  flat group's title, the one header that carries the item view switch, and list versus grid.
//

import Foundation
import SwiftUI

nonisolated enum ListDetailRowTrailing: Equatable, Sendable {
    /// The chevron to Item detail.
    case chevron
    /// A circular Buy button in place of the chevron.
    case buy
    /// Nothing (a gallery card without a Buy button).
    case nothing
}

nonisolated enum ListDetailPillPlacement: Equatable, Sendable {
    /// Same line as the priority and price.
    case onMetaLine
    /// Its own line under the meta line.
    case belowMeta
    /// No pill (available items and every blind view).
    case none
}

nonisolated struct ListDetailRowLayout: Equatable, Sendable {
    let mode: ListItemViewMode
    let trailing: ListDetailRowTrailing
    /// "Record purchase of NAME" when the row has a Buy button.
    let buyLabel: String?
    /// True for Already bought only. The name is dimmed, never struck through.
    let dimsName: Bool
    /// Surprise first, then the state pill. Empty for blind kinds and available items.
    let pills: [ListItemPill]
    /// Price and quantity ("$45.00 · Qty 2"), without the priority word that the bars already show.
    let detailText: String?
    /// `detailText` as drawn: a non-breaking space before each "·", so a wrapped line never starts with it.
    /// `detailText` stays the plain text.
    let displayDetailText: String?
    /// The content model's label: name, priority, price, then (sighted only) the state words.
    let accessibilityLabel: String

    init(row: ListDetailItemRow, description: ListDetailRowDescription, mode: ListItemViewMode) {
        self.mode = mode
        self.trailing = row.showsBuy ? .buy : (mode == .gallery ? .nothing : .chevron)
        self.buyLabel = row.showsBuy ? "Record purchase of \(row.item.name)" : nil
        self.dimsName = row.dimsName
        self.pills = row.pills
        let detail = Self.detailText(metaLine: description.metaLine, priorityWord: row.priority.word)
        self.detailText = detail
        self.displayDetailText = detail.map { Self.displayText($0) }
        self.accessibilityLabel = description.accessibilityLabel
    }

    func pillPlacement(dynamicTypeSize: DynamicTypeSize) -> ListDetailPillPlacement {
        guard !pills.isEmpty else { return .none }
        switch mode {
        case .detailed, .gallery:
            return .belowMeta
        case .compact:
            // F6: always the meta line; the row's ViewThatFits wraps the pill below only when it does not fit.
            return .onMetaLine
        }
    }

    /// A Detailed or Compact row drops its thumbnail at accessibility sizes (as the Dashboard rows drop their
    /// avatar), so the words keep the width. A gallery card keeps its image tile.
    func showsThumbnail(dynamicTypeSize: DynamicTypeSize) -> Bool {
        mode == .gallery || !dynamicTypeSize.isAccessibilitySize
    }

    /// At accessibility sizes the Buy button goes under the words instead of beside them: a button that scales
    /// with the text would leave the name about half the width and break it inside words.
    func stacksBuy(dynamicTypeSize: DynamicTypeSize) -> Bool {
        trailing == .buy && dynamicTypeSize.isAccessibilitySize
    }

    private static func displayText(_ plain: String) -> String {
        NonBreakingText.joinedWithDots(plain.components(separatedBy: " · "))
    }

    /// "High · $45.00 · Qty 2" becomes "$45.00 · Qty 2"; "Medium" alone becomes nil.
    private static func detailText(metaLine: String, priorityWord: String) -> String? {
        let separator = " · "
        guard metaLine.hasPrefix(priorityWord) else { return metaLine.isEmpty ? nil : metaLine }
        var rest = String(metaLine.dropFirst(priorityWord.count))
        if rest.hasPrefix(separator) { rest = String(rest.dropFirst(separator.count)) }
        return rest.isEmpty ? nil : rest
    }
}

nonisolated enum ListDetailGroupsLayout {

    /// The title of the flat group of a blind view: YOUR ITEMS for the recipient, ITEMS for everyone else.
    static func flatTitle(viewKind: ListDetailViewKind) -> String {
        viewKind == .recipient ? "Your items" : "Items"
    }

    /// The item view switch sits on the first group's header only.
    static func showsViewSwitch(groupIndex: Int) -> Bool {
        groupIndex == 0
    }

    static func usesGrid(mode: ListItemViewMode) -> Bool {
        mode == .gallery
    }

    /// Compact rows of a group share one card with hairlines; Detailed rows are cards of their own.
    static func groupsRowsInOneCard(mode: ListItemViewMode) -> Bool {
        mode == .compact
    }

    /// The tint of the priority bars: brand green on the recipient's own list (as the avatar), otherwise the
    /// person's hue.
    static func barStyle(isOwnList: Bool, hue: PersonHue) -> AvatarTileStyle {
        isOwnList ? .own : .person(hue)
    }

    static func headerState(
        kind: ListDetailGroupKind, count: Int, hue: PersonHue, recipientName: String, viewKind: ListDetailViewKind
    ) -> ListGroupHeaderState {
        ListGroupHeaderState(
            kind: kind, count: count, hue: hue, recipientName: recipientName,
            flatTitle: flatTitle(viewKind: viewKind)
        )
    }
}
