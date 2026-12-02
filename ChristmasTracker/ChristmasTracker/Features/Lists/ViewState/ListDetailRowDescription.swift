//
//  ListDetailRowDescription.swift
//  ChristmasTracker
//
//  LST1-6a / spec 10: row meta line and accessibility label, and the empty state (spec 7).
//  Blind kinds never get state words, counts or "Surprise".
//

import Foundation

nonisolated struct ListDetailRowDescription: Equatable, Sendable {
    /// "High · $45.00 · Qty 2": priority word, price when known, "Qty n" only above one.
    let metaLine: String
    /// "NAME. High priority. $45.00." then, for the sighted kind, "Surprise." and the state words.
    let accessibilityLabel: String

    static func descriptions(
        groups: [ListDetailGroup], viewKind: ListDetailViewKind, currencyCode: String, locale: Locale
    ) -> [String: ListDetailRowDescription] {
        var result: [String: ListDetailRowDescription] = [:]
        for row in groups.flatMap(\.rows) {
            result[row.id] = make(row: row, viewKind: viewKind, currencyCode: currencyCode, locale: locale)
        }
        return result
    }

    static func make(
        row: ListDetailItemRow, viewKind: ListDetailViewKind, currencyCode: String, locale: Locale
    ) -> ListDetailRowDescription {
        let item = row.item
        let price = item.expectedUnitPrice.map { MoneyText.currency($0, code: currencyCode, locale: locale) }

        var meta = [row.priority.word]
        if let price { meta.append(price) }
        if item.quantityRequested > 1 { meta.append("Qty \(item.quantityRequested)") }

        var sentences = [item.name, "\(row.priority.word) priority"]
        if let price { sentences.append(price) }
        if viewKind == .sighted { sentences.append(contentsOf: stateSentences(row: row)) }

        return ListDetailRowDescription(
            metaLine: meta.joined(separator: " · "),
            accessibilityLabel: sentences.map { "\($0)." }.joined(separator: " ")
        )
    }

    /// "Surprise" for off-list items, then exactly one state phrase ("Available" when no pill applies).
    private static func stateSentences(row: ListDetailItemRow) -> [String] {
        var result: [String] = []
        if row.item.offList { result.append(ListItemPill.surprise.text) }
        let state = row.pills.first { $0 != .surprise }
        result.append(state?.text ?? "Available")
        return result
    }
}

// MARK: - Empty state

nonisolated struct ListDetailEmptyState: Equatable, Sendable {
    let title: String
    let message: String
    /// Nil when there is no add action.
    let buttonTitle: String?
    /// The own list (recipient) shows the gift tile.
    let usesGiftTile: Bool

    static func make(recipientName: String, actions: ListDetailActions) -> ListDetailEmptyState {
        let isRecipient = actions.viewKind == .recipient
        guard let plus = actions.plus else {
            return ListDetailEmptyState(
                title: "Nothing here yet", message: "Items will show up here when someone adds them.",
                buttonTitle: nil, usesGiftTile: isRecipient
            )
        }
        let button = plus == .addSurprise ? "Add a surprise gift" : "Add the first item"
        return ListDetailEmptyState(
            title: "No items yet",
            message: isRecipient ? "Add things you'd like to receive." : "Add the first item to \(recipientName)'s list.",
            buttonTitle: button, usesGiftTile: isRecipient
        )
    }
}
