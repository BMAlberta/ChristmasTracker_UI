//
//  ItemFormHeader.swift
//  ChristmasTracker
//
//  FRM1-5 (spec 04 sections 5.1, 8): the words of the green header of the Add item and Edit item forms. The chip and
//  the surprise sentence are shown only to a caller who may know the item is hidden (`canAddOffList`); the recipient
//  on their own list, and anyone editing, see no wording about hidden items.
//

import Foundation

nonisolated struct ItemFormHeader: Equatable, Sendable {
    let title: String
    let headline: String
    let supporting: String
    /// "Surprise · NAME won't see this", or nil.
    let chip: String?

    /// Add item. `recipientName` is used as given (the form does not rewrite it).
    static func add(capabilities: ListCapabilities, recipientName: String) -> ItemFormHeader {
        if ItemPermissions(capabilities: capabilities).showsOffListNotice {
            return ItemFormHeader(
                title: "Add an item",
                headline: "Add a surprise gift",
                supporting: "Other family members can see it.",
                chip: "Surprise · " + recipientName + " won't see this"
            )
        }
        return ItemFormHeader(
            title: "Add an item",
            headline: "What would you like to add?",
            supporting: "Name and description are all it needs.",
            chip: nil
        )
    }

    /// Edit item: the same words for every item, a surprise included.
    static let edit = ItemFormHeader(
        title: "Edit item",
        headline: "Update the details",
        supporting: "Only the fields you change are saved.",
        chip: nil
    )
}
